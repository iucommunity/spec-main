import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/video_feed/event_video_feed_page.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';

class EventVideoFeed extends StatefulWidget {
  final String eventId;
  final String organizerId;
  final bool isAttendee;

  const EventVideoFeed({
    super.key,
    required this.eventId,
    required this.organizerId,
    this.isAttendee = false,
  });

  @override
  State<EventVideoFeed> createState() => _EventVideoFeedState();
}

class _EventVideoFeedState extends State<EventVideoFeed> {
  final _me = AuthService.me!.uid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('videos')
          .where('event_id', isEqualTo: widget.eventId)
          .where(Filter.or(
            Filter('who_can_see', isEqualTo: 'everyone'),
            Filter('user.id', isEqualTo: _me),
            Filter('allowed_users', arrayContains: _me),
          ))
          .orderBy('score', descending: true)
          .limit(20)
          .snapshots(),
      builder: (context, snapshot) {
        final allVideos = (snapshot.data?.docs ?? [])
            .map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              // CRITICAL: Exclude live streams from event videos widget
              // Live streams should only be accessible via the dedicated "Join Event" button
              // Check for any video marked as live, regardless of status
              final isLive = data['is_live'] == true;
              final videoStatus = data['video_status'] as String?;
              final isLiveStatus = videoStatus != null &&
                  (videoStatus.contains('live') || videoStatus.contains('processing'));

              if (isLive || isLiveStatus) {
                debugPrint('Filtered out live stream video: ${data['id']} - isLive: $isLive, status: $videoStatus');
                return null;
              }
              return VideoModel.fromJson(data, doc.id);
            })
            .whereType<VideoModel>()
            .where((v) =>
                (v.publishStatus == 'approved') ||
                (v.publishStatus != 'approved' && v.user.id == _me))
            .toList();
        final isLoading = snapshot.connectionState == ConnectionState.waiting;

        // Split into ad videos (organizer) and attendee feeds
        final adVideos = allVideos
            .where((v) => v.user.id == widget.organizerId)
            .toList();
        final feedVideos = allVideos
            .where((v) => v.user.id != widget.organizerId)
            .toList();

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
                if (_me != widget.organizerId && widget.isAttendee)
                  GestureDetector(
                    onTap: () => context.push('/record_video', extra: {
                      'eventId': widget.eventId,
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: AppGradients.primary,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          Icon(Icons.videocam_outlined,
                              size: 14, color: Colors.white),
                          Text(
                            'Submit Video Feed',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            if (isLoading)
              const SizedBox(
                height: 160,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else ...[
              // ── Ad Videos (organizer) — horizontal scroll ──
              if (adVideos.isNotEmpty)
                SizedBox(
                  height: 240,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: adVideos.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => _AdVideoCard(video: adVideos[i]),
                  ),
                )
              else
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
                        'No ad videos yet',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),

              // ── Video Feeds (attendees) — count widget ──
              _buildFeedCountWidget(feedVideos),
            ],
          ],
        );
      },
    );
  }

  Widget _buildFeedCountWidget(List<VideoModel> feedVideos) {
    final count = feedVideos.length;
    return GestureDetector(
      onTap: count > 0
          ? () {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => EventVideoFeedPage(
                  eventId: widget.eventId,
                  organizerId: widget.organizerId,
                ),
              ));
            }
          : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.glassFillLight,
          border: Border.all(color: AppColors.glassBorder),
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: Row(
          children: [
            Icon(
              count > 0
                  ? Icons.video_library_rounded
                  : Icons.video_library_outlined,
              size: 20,
              color:
                  count > 0 ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                count > 0
                    ? '$count Video Feed${count == 1 ? '' : 's'}'
                    : 'No video feeds yet',
                style: TextStyle(
                  fontSize: 15,
                  color: count > 0
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ),
            if (count > 0)
              const Icon(IconlyLight.arrow_right_2,
                  size: 16, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Full-width ad video card with thumbnail, "Ad" badge, expandable description, likes.
class _AdVideoCard extends StatefulWidget {
  final VideoModel video;
  const _AdVideoCard({required this.video});

  @override
  State<_AdVideoCard> createState() => _AdVideoCardState();
}

class _AdVideoCardState extends State<_AdVideoCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final thumbUrl = video.thumbUrl;
    final hasThumb = thumbUrl != null && thumbUrl.isNotEmpty;
    final isReady = video.playbackId != null && video.playbackId!.isNotEmpty;
    final desc = video.description;
    final words = desc.split(RegExp(r'\s+'));
    final isLong = words.length > 30;
    final displayText =
        isLong && !_expanded ? '${words.take(30).join(' ')}...' : desc;

    return GestureDetector(
      onTap: isReady
          ? () {
              showCupertinoModalPopup(
                context: context,
                useRootNavigator: true,
                builder: (_) => VideoItemPage(
                      video: video,
                      play: true,
                      displayMode: VideoDisplayMode.avatarHeartComment,
                    ),
              );
            }
          : null,
      child: Container(
        width: 250,
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Thumbnail with Ad badge
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadii.md),
              ),
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: hasThumb
                        ? CachedNetworkImage(
                            imageUrl: thumbUrl,
                            fit: BoxFit.cover,
                            memCacheHeight: 400,
                            errorWidget: (_, __, ___) => Container(
                              color: AppColors.surface,
                              child: const Icon(Icons.videocam,
                                  size: 40, color: AppColors.textMuted),
                            ),
                          )
                        : Container(
                            color: AppColors.surface,
                            child: const Icon(Icons.videocam,
                                size: 40, color: AppColors.textMuted),
                          ),
                  ),
                  // Play overlay or Processing indicator
                  Positioned.fill(
                    child: Center(
                      child: isReady
                          ? Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.5),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.play_arrow_rounded,
                                  size: 28, color: Colors.white),
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(AppRadii.sm),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Processing...',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                  // Ad badge
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppRadii.xs),
                      ),
                      child: const Text(
                        'Ad',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Info section with expandable description
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    displayText,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                      height: 1.3,
                    ),
                  ),
                  if (isLong) ...[
                    const SizedBox(height: 4),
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
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(IconlyLight.heart,
                          size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        video.totalLikes.toString(),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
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
