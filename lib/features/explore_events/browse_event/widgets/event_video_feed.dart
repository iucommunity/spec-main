import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/video_feed/attached_videos.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';

class EventVideoFeed extends StatefulWidget {
  final String eventId;
  final String organizerId;

  const EventVideoFeed({
    super.key,
    required this.eventId,
    required this.organizerId,
  });

  @override
  State<EventVideoFeed> createState() => _EventVideoFeedState();
}

class _EventVideoFeedState extends State<EventVideoFeed> {
  late Future<List<VideoModel>> _videosFuture;
  late Future<bool> _isAttendeeFuture;
  final _me = AuthService.me!.uid;

  @override
  void initState() {
    super.initState();
    _videosFuture = _fetchVideos();
    _isAttendeeFuture = _checkIsAttendee();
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
        .limit(10)
        .get();

    return snapshot.docs
        .map((doc) =>
            VideoModel.fromJson(doc.data(), doc.id))
        .toList();
  }

  Future<bool> _checkIsAttendee() async {
    if (_me == widget.organizerId) return false;
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(_me)
        .collection('tickets')
        .where('event.id', isEqualTo: widget.eventId)
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<VideoModel>>(
      future: _videosFuture,
      builder: (context, snapshot) {
        final videos = snapshot.data ?? [];
        final isLoading = snapshot.connectionState == ConnectionState.waiting;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            // Section header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Event Videos',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (videos.length > 3)
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) =>
                            AttachedVideos(eventId: widget.eventId),
                      ));
                    },
                    child: const Text(
                      'View All',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
              ],
            ),

            // Video thumbnails
            if (isLoading)
              const SizedBox(
                height: 160,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (videos.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 32),
                decoration: BoxDecoration(
                  color: AppColors.glassFill,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child: Column(
                  spacing: 8,
                  children: [
                    Icon(Icons.videocam_off_outlined,
                        size: 36,
                        color: AppColors.textMuted.withValues(alpha: 0.5)),
                    const Text(
                      'No videos yet',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                height: 200,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: videos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    return _VideoThumbnail(
                      video: videos[index],
                      isOrganizer:
                          videos[index].user.id == widget.organizerId,
                    );
                  },
                ),
              ),

            // Submit Video button for attendees
            FutureBuilder<bool>(
              future: _isAttendeeFuture,
              builder: (context, attendeeSnapshot) {
                if (attendeeSnapshot.data != true) {
                  return const SizedBox.shrink();
                }
                return GestureDetector(
                  onTap: () => context.push('/record_video'),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        Icon(Icons.videocam_rounded,
                            size: 20, color: AppColors.primary),
                        Text(
                          'Record a Video',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _VideoThumbnail extends StatelessWidget {
  final VideoModel video;
  final bool isOrganizer;

  const _VideoThumbnail({
    required this.video,
    required this.isOrganizer,
  });

  @override
  Widget build(BuildContext context) {
    final thumbUrl = video.thumbUrl;
    final hasThumb = thumbUrl != null && thumbUrl.isNotEmpty;

    return GestureDetector(
      onTap: () {
        showCupertinoModalPopup(
          context: context,
          useRootNavigator: true,
          builder: (context) => VideoItemPage(video: video, play: true),
        );
      },
      child: Container(
        width: 130,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadii.md),
                    ),
                    child: hasThumb
                        ? CachedNetworkImage(
                            imageUrl: thumbUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              color: AppColors.surface,
                              child: const Icon(Icons.videocam,
                                  color: AppColors.textMuted),
                            ),
                          )
                        : Container(
                            color: AppColors.surface,
                            child: const Icon(Icons.videocam,
                                color: AppColors.textMuted),
                          ),
                  ),
                  // Play button overlay
                  Center(
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        size: 22,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  // Organizer badge
                  if (isOrganizer)
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppRadii.xs),
                        ),
                        child: const Text(
                          'Ad',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Info row
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      video.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(IconlyLight.heart,
                      size: 12, color: AppColors.textMuted),
                  const SizedBox(width: 2),
                  Text(
                    video.totalLikes.toString(),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
