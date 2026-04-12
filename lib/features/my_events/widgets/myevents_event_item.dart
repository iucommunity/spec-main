import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';

class MyEventsEventItem extends StatelessWidget {
  final EventModel event;
  const MyEventsEventItem({super.key, required this.event});

  (Color, Color, String) _statusBadge() {
    final isLive = event.status == 'editable' &&
        event.start.isBefore(DateTime.now());
    if (isLive) {
      return (
        AppColors.primary.withValues(alpha: 0.15),
        AppColors.primary,
        'Live',
      );
    }
    return switch (event.status) {
      'editable' => (
        AppColors.success.withValues(alpha: 0.15),
        AppColors.success,
        'Upcoming',
      ),
      'processing' => (
        AppColors.warning.withValues(alpha: 0.15),
        AppColors.warning,
        'Processing',
      ),
      'finished' => (
        AppColors.primary.withValues(alpha: 0.15),
        AppColors.primary,
        'Finished',
      ),
      'cancelled' => (
        AppColors.error.withValues(alpha: 0.15),
        AppColors.error,
        'Cancelled',
      ),
      'payout_pending' => (
        AppColors.warning.withValues(alpha: 0.15),
        AppColors.warning,
        'Payout Pending',
      ),
      _ => (AppColors.glassFill, AppColors.textMuted, event.status),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = _statusBadge();
    return Container(
      decoration: BoxDecoration(
        color: AppColors.glassFillLight,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.sm),
                child: CachedNetworkImage(
                  imageUrl: event.imageUrls[0],
                  width: 80,
                  height: 80,
                  memCacheHeight: 160,
                  memCacheWidth: 160,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: AppColors.surface),
                  errorWidget: (_, __, ___) => Container(
                    width: 80,
                    height: 80,
                    color: AppColors.surface,
                    child: const Icon(Icons.event,
                        color: AppColors.textMuted, size: 28),
                  ),
                ),
              ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        event.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Type badge (Online/Offline)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        event.isOnline ? 'Online' : 'Offline',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(IconlyLight.calendar,
                        size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        formatDateTimeRange(event.start, event.end),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(IconlyLight.location,
                        size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        event.venueTitle ?? 'Not Set',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.textMuted, size: 20),
        ],
      ),
    ),
    // Pending video feeds badge — bottom right of whole card
    Positioned(
      right: 8,
      bottom: 8,
      child: _PendingVideoBadge(eventId: event.id),
    ),
        ],
      ),
    );
  }
}

class _PendingVideoBadge extends StatelessWidget {
  final String eventId;
  const _PendingVideoBadge({required this.eventId});

  @override
  Widget build(BuildContext context) {
    final me = AuthService.me!.uid;
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('videos')
          .where('event_id', isEqualTo: eventId)
          .where(Filter.or(
            Filter('who_can_see', isEqualTo: 'everyone'),
            Filter('user.id', isEqualTo: me),
            Filter('allowed_users', arrayContains: me),
          ))
          .snapshots(),
      builder: (context, snapshot) {
        final count = (snapshot.data?.docs ?? [])
            .where((doc) =>
                (doc.data() as Map<String, dynamic>)['publish_status'] ==
                'pending_approval')
            .length;
        if (count == 0) return const SizedBox.shrink();
        return Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.glassFill,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Center(
                child: Icon(Icons.videocam_outlined,
                    size: 15, color: AppColors.textPrimary),
              ),
              Positioned(
                top: -3,
                right: -3,
                child: Container(
                  width: count > 9 ? null : 14,
                  height: 14,
                  padding: EdgeInsets.symmetric(
                    horizontal: count > 9 ? 3 : 0,
                  ),
                  decoration: count > 9
                      ? BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(7),
                        )
                      : const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                  child: Center(
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: const TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
