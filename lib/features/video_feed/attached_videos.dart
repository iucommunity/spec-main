import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/video_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';

class AttachedVideos extends StatefulWidget {
  final String eventId;
  final String? organizerId;
  const AttachedVideos({super.key, required this.eventId, this.organizerId});

  @override
  _AttachedVideosState createState() => _AttachedVideosState();
}

class _AttachedVideosState extends State<AttachedVideos> {
  final _me = AuthService.me!.uid;
  int _refreshKey = 0;
  String? _organizerId;

  @override
  void initState() {
    super.initState();
    _organizerId = widget.organizerId;
    if (_organizerId == null) _resolveOrganizer();
  }

  Future<void> _resolveOrganizer() async {
    final doc = await FirebaseFirestore.instance
        .collection('events')
        .doc(widget.eventId)
        .get();
    if (doc.exists && mounted) {
      setState(() => _organizerId = doc.data()?['user_id'] as String?);
    }
  }

  Future<List<VideoModel>> _fetchVideos() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('videos')
        .where('event_id', isEqualTo: widget.eventId)
        .where(Filter.or(
          Filter('who_can_see', isEqualTo: 'everyone'),
          Filter('user.id', isEqualTo: _me),
          Filter('allowed_users', arrayContains: _me),
        ))
        .orderBy('score', descending: true)
        .get();

    return snapshot.docs
        .map((doc) {
          final data = doc.data();
          // CRITICAL: Exclude live streams from event videos
          final isLive = data['is_live'] == true;
          final videoStatus = data['video_status'] as String?;
          final isLiveStatus = videoStatus != null &&
              (videoStatus.contains('live') || videoStatus.contains('processing'));

          if (isLive || isLiveStatus) return null;
          return VideoModel.fromJson(data, doc.id);
        })
        .whereType<VideoModel>()
        .where((v) =>
            // Exclude ad videos (organizer's)
            (_organizerId == null || v.user.id != _organizerId) &&
            ((v.publishStatus == 'approved') ||
                (v.publishStatus != 'approved' && v.user.id == _me)))
        .toList();
  }

  Future<void> _deleteVideo(VideoModel video) async {
    final result = await AppHelper.showAlert(
      context: context,
      title: 'Delete Video',
      content: 'Are you sure you want to delete this video?',
      showCancelButton: true,
    );
    if (result == 'Cancel' || result == null) return;
    AppHelper.setShowLoading(true);
    try {
      await VideoService.deleteVideo(video.id);
      if (mounted) setState(() => _refreshKey++);
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
            context: context, content: 'Failed to delete video');
      }
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: const GlassAppBar(title: 'Event Videos'),
      body: SafeArea(
        top: false,
        child: FutureBuilder<List<VideoModel>>(
          key: ValueKey('attached_$_refreshKey'),
          future: _fetchVideos(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }
            final videos = snapshot.data ?? [];
            if (videos.isEmpty) {
              return const Center(
                child: Text(
                  'No videos yet',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.textMuted,
                  ),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              itemCount: videos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final video = videos[index];
                return _EnhancedVideoItem(
                  video: video,
                  isOwnerOrOrganizer: true,
                  onTap: () async {
                    if (video.playbackId == null ||
                        video.playbackId!.isEmpty) {
                      AppHelper.showAlert(
                          context: context,
                          content:
                              'Video is still processing. Please check back later.');
                      return;
                    }
                    await showCupertinoModalPopup(
                      context: context,
                      useRootNavigator: true,
                      builder: (_) => VideoItemPage(
                            video: video,
                            play: true,
                            displayMode: VideoDisplayMode.avatarHeartComment,
                          ),
                    );
                    if (mounted) setState(() {});
                  },
                  onDelete: () => _deleteVideo(video),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _EnhancedVideoItem extends StatefulWidget {
  final VideoModel video;
  final bool isOwnerOrOrganizer;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _EnhancedVideoItem({
    required this.video,
    required this.isOwnerOrOrganizer,
    required this.onTap,
    required this.onDelete,
  });

  @override
  State<_EnhancedVideoItem> createState() => _EnhancedVideoItemState();
}

class _EnhancedVideoItemState extends State<_EnhancedVideoItem> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final thumbUrl = video.thumbUrl;
    final hasThumb = thumbUrl != null && thumbUrl.isNotEmpty;
    final desc = video.description;
    final words = desc.split(RegExp(r'\s+'));
    final isLong = words.length > 16;
    final displayText =
        isLong && !_expanded ? '${words.take(16).join(' ')}...' : desc;

    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.translucent,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.glassBorder),
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.xs),
              child: hasThumb
                  ? CachedNetworkImage(
                      imageUrl: thumbUrl,
                      width: 80,
                      height: 120,
                      memCacheHeight: 240,
                      memCacheWidth: 160,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        width: 80,
                        height: 120,
                        color: AppColors.surface,
                        child: const Icon(Icons.videocam,
                            color: AppColors.textMuted),
                      ),
                    )
                  : Container(
                      width: 80,
                      height: 120,
                      color: AppColors.surface,
                      child: const Icon(Icons.videocam,
                          color: AppColors.textMuted),
                    ),
            ),
            // Info column
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  // Submitter info
                  Row(
                    spacing: 8,
                    children: [
                      AvatarWidget(
                        avatarUrl: video.user.avatarUrl,
                        name: video.user.firstName,
                        radius: 14,
                      ),
                      Expanded(
                        child: Text(
                          '${video.user.firstName} ${video.user.lastName}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  // Description with more/less
                  Text(
                    displayText,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                  if (isLong)
                    GestureDetector(
                      onTap: () => setState(() => _expanded = !_expanded),
                      child: Text(
                        _expanded ? 'less' : 'more',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  // Likes + Comments
                  Row(
                    spacing: 12,
                    children: [
                      Row(
                        spacing: 4,
                        children: [
                          const Icon(IconlyLight.heart,
                              size: 16, color: AppColors.textMuted),
                          Text(
                            video.totalLikes.toString(),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        spacing: 4,
                        children: [
                          const Icon(IconlyLight.chat,
                              size: 16, color: AppColors.textMuted),
                          Text(
                            (video.totalComments ?? 0).toString(),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Delete icon
            if (widget.isOwnerOrOrganizer)
              GestureDetector(
                onTap: widget.onDelete,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(IconlyLight.delete,
                      size: 18, color: AppColors.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
