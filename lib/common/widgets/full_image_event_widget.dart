import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/common/widgets/event_attendees_widget.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

class FullImageEventWidget extends StatelessWidget {
  FullImageEventWidget({super.key, required this.event});
  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: MediaQuery.of(context).size.width - 48,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: AppColors.glassBorder),
          boxShadow: AppEffects.cardShadow,
        ),
        child: Stack(
          children: [
            // Background image
            Positioned.fill(
              child: CachedNetworkImage(
                imageUrl: event.imageUrls[0],
                fit: BoxFit.cover,
                memCacheHeight: 800,
                placeholder: (_, __) => Container(color: AppColors.surface),
                errorWidget: (_, __, ___) =>
                    Container(color: AppColors.surface),
              ),
            ),
            // Scrim overlay
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppGradients.imageScrimBottom,
                ),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Stack(
                children: [
                  // Ticket badge top left
                  Positioned(
                    top: 0,
                    left: 0,
                    child: _TicketBadge(eventId: event.id),
                  ),
                  // Date badge top right
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 6, horizontal: 8),
                      decoration: BoxDecoration(
                        color: AppColors.glassFill,
                        borderRadius:
                            BorderRadius.circular(AppRadii.sm),
                        border:
                            Border.all(color: AppColors.glassBorderSubtle),
                      ),
                      child: Column(
                        children: [
                          Text(
                            event.start.day.toString(),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 28,
                              height: 1,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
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
                                fontSize: 16,
                                height: 1,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Bottom info
                  Positioned(
                    left: 0,
                    bottom: 0,
                    right: 60,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.name,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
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
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: EventAttendeesWidget(
                                  eventId: event.id,
                                  attendeeCount: event.attendeeCount,
                                  recentAttendees: event.recentAttendees,
                                  avatarRadius: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // Badges row at bottom right
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            // Type badge (Online/Offline)
                            Container(
                              margin: const EdgeInsets.only(right: 8),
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
                            // Price badge
                            _buildPriceBadge(event),
                          ],
                        ),
                      ],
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

  Widget _buildPriceBadge(EventModel event) {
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
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      );
    }
    final price = event.tickets.first.price ?? 0;
    final label = payType == 'USDC'
        ? '${price.toStringAsFixed(0)} USDC'
        : '\$${price.toStringAsFixed(2)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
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
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.glassFill,
            borderRadius: BorderRadius.circular(AppRadii.xs),
            border: Border.all(color: AppColors.glassBorderSubtle),
          ),
          child: const Icon(Icons.confirmation_num_outlined,
              size: 16, color: AppColors.primary),
        );
      },
    );
  }
}
