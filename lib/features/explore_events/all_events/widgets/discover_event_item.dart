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

class DiscoverEventItem extends StatefulWidget {
  final EventModel event;
  const DiscoverEventItem({super.key, required this.event});

  @override
  State<DiscoverEventItem> createState() => _DiscoverEventItemState();
}

class _DiscoverEventItemState extends State<DiscoverEventItem> {
  String getFormattedDate(DateTime datetime) {
    return DateFormat('E, d MMM yyyy').format(datetime);
  }

  String getFormattedTimeRange(DateTime start, DateTime end) {
    return '${DateFormat('HH:mm').format(start)} - ${DateFormat('HH:mm').format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.glassFillLight,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: AppEffects.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image with date badge
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppRadii.lg),
                  topRight: Radius.circular(AppRadii.lg),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: CachedNetworkImage(
                    memCacheHeight: 440,
                    imageUrl: widget.event.imageUrls.isEmpty
                        ? ''
                        : widget.event.imageUrls[0],
                    height: 220,
                    fit: BoxFit.cover,
                    placeholder: (_, __) =>
                        Container(height: 220, color: AppColors.surface),
                    errorWidget: (_, __, ___) => Container(
                      height: 220,
                      color: AppColors.surface,
                      child: const Icon(Icons.image_not_supported_outlined,
                          color: AppColors.textMuted, size: 40),
                    ),
                  ),
                ),
              ),
              // Scrim
              Positioned.fill(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: AppGradients.imageScrimBottom,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppRadii.lg),
                      topRight: Radius.circular(AppRadii.lg),
                    ),
                  ),
                ),
              ),
              // Ticket badge
              Positioned(
                top: 12,
                left: 12,
                child: _TicketBadge(eventId: widget.event.id),
              ),
              // Date badge
              Positioned(
                bottom: 12,
                right: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                    border: Border.all(color: AppColors.glassBorderSubtle),
                  ),
                  child: Column(
                    children: [
                      Text(
                        widget.event.start.day.toString(),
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
                              .format(widget.event.start)
                              .toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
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
            ],
          ),
          // Content
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.event.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                // DateTime
                Row(
                  children: [
                    const Icon(IconlyLight.calendar,
                        size: 15, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        formatDateTimeRange(
                            widget.event.start, widget.event.end),
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Venue
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(IconlyLight.location,
                        size: 15, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.event.venueTitle ?? 'Not Set',
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary),
                          ),
                          if (widget.event.fullAddress != null)
                            Text(
                              widget.event.fullAddress!,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (widget.event.attendeeCount > 0)
                      Expanded(
                        child: EventAttendeesWidget(
                            eventId: widget.event.id,
                            attendeeCount: widget.event.attendeeCount,
                            recentAttendees: widget.event.recentAttendees,
                            avatarRadius: 12),
                      ),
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
                        widget.event.isOnline ? 'Online' : 'Offline',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    if (widget.event.attendeeCount == 0)
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.textMuted.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: const Text(
                          'No attendees yet',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    _buildPriceBadge(),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceBadge() {
    final event = widget.event;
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
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xCC131A35),
            borderRadius: BorderRadius.circular(AppRadii.xs),
            border: Border.all(color: AppColors.glassBorderSubtle),
          ),
          child: const Icon(Icons.confirmation_num_outlined,
              size: 18, color: AppColors.primary),
        );
      },
    );
  }
}
