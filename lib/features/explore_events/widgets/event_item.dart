import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/common/widgets/event_attendees_widget.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';

class EventUIItem extends StatelessWidget {
  final EventModel event;
  const EventUIItem({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    const double cardWidth = 250;

    return GestureDetector(
      onTap: () => context.push('/explore_events/${event.id}'),
      child: SizedBox(
        width: cardWidth,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.glassBorder),
            boxShadow: AppEffects.cardShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image + date badge
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      child: CachedNetworkImage(
                        memCacheHeight: 300,
                        imageUrl: event.imageUrls.isEmpty
                            ? ''
                            : event.imageUrls[0],
                        width: double.infinity,
                        height: 150,
                        fit: BoxFit.cover,
                        placeholder: (_, __) =>
                            Container(color: AppColors.surface),
                        errorWidget: (_, __, ___) => Container(
                          color: AppColors.surface,
                          child: const Icon(Icons.image_not_supported_outlined,
                              color: AppColors.textMuted, size: 32),
                        ),
                      ),
                    ),
                    // Scrim
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                              gradient: AppGradients.imageScrimBottom),
                        ),
                      ),
                    ),
                    // Ticket badge
                    Positioned(
                      top: 6,
                      left: 6,
                      child: _TicketBadge(eventId: event.id),
                    ),
                    // Date badge
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 4, horizontal: 6),
                        decoration: BoxDecoration(
                          color: AppColors.glassFill,
                          borderRadius:
                              BorderRadius.circular(AppRadii.xs),
                          border:
                              Border.all(color: AppColors.glassBorderSubtle),
                        ),
                        child: Column(
                          children: [
                            Text(
                              event.start.day.toString(),
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                height: 1,
                              ),
                            ),
                            ShaderMask(
                              shaderCallback: (bounds) =>
                                  AppGradients.primary.createShader(bounds),
                              child: Text(
                                DateFormat('MMM')
                                    .format(event.start)
                                    .toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  height: 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Column(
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
                              maxLines: 1,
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
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(IconlyLight.calendar,
                              size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              formatDateTimeRange(event.start, event.end),
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textSecondary),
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
                                  fontSize: 12, color: AppColors.textSecondary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: EventAttendeesWidget(
                                eventId: event.id,
                                attendeeCount: event.attendeeCount,
                                recentAttendees: event.recentAttendees,
                                avatarRadius: 12,
                                isOnline: event.isOnline,
                                payType: event.payType),
                          ),
                          _buildPriceBadge(),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPriceBadge() {
    final payType = event.payType;
    if (payType == null || payType == 'Free' || event.tickets.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: const Text(
          'Free',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      );
    }
    final price = event.tickets.first.price ?? 0;
    // USDC label dropped along with the blockchain layer — every paid
    // event is now Stripe (USD) priced.
    final label = '\$${price.toStringAsFixed(2)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _TicketBadge extends StatelessWidget {
  final String eventId;
  const _TicketBadge({required this.eventId});

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.me?.uid;
    if (uid == null) return const SizedBox.shrink();
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collectionGroup('tickets')
          .where('event.id', isEqualTo: eventId)
          .where('user_id', isEqualTo: uid)
          .limit(1)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }
        return Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: const Color(0xCC131A35),
            borderRadius: BorderRadius.circular(AppRadii.xs),
            border: Border.all(color: AppColors.glassBorderSubtle),
          ),
          child: const Icon(Icons.confirmation_num_outlined,
              size: 14, color: AppColors.primary),
        );
      },
    );
  }
}
