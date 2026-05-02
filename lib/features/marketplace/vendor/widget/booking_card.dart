import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

class BookingCard extends StatelessWidget {
  final Map<String, dynamic> booking;
  final String bookingId;
  final bool isVendor;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;
  final VoidCallback? onTap;

  const BookingCard({
    super.key,
    required this.booking,
    required this.bookingId,
    this.isVendor = true,
    this.onAccept,
    this.onDecline,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = booking['status'] ?? 'pending';
    final title = booking['listing_title'] ?? 'Booking';
    final price = (booking['price'] ?? 0).toDouble();
    // If the customer counter-offered, we want the vendor to see the
    // proposed amount as the primary price on the card (with the original
    // shown as a strikethrough beside it).
    final proposedPrice = (booking['proposed_price'] as num?)?.toDouble();
    // The amount the vendor should focus on: proposed if present, otherwise
    // the original list price.
    final headlinePrice = proposedPrice ?? price;
    final eventDate = booking['event_date'] as Timestamp?;
    // Cast through num? so an int stored in Firestore doesn't crash the
    // strict `as int?` cast.
    final persons = (booking['persons'] as num?)?.toInt();
    final listingId = booking['listing_id'] ?? '';
    final listingType = booking['listing_type'] ?? '';

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
      width: 250,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.glassFillLight,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: AppColors.glassBorder),
          boxShadow: AppEffects.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Image + date badge
              _BookingImage(
                listingId: listingId,
                listingType: listingType,
                eventDate: eventDate,
              ),
              const SizedBox(height: 10),
              // Title + status
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  _buildStatusBadge(status),
                ],
              ),
              // Event title
              if (booking['event_id'] != null)
                _BookingEventName(eventId: booking['event_id'] as String),
              const SizedBox(height: 6),
              // Price + persons. When the customer counter-offered, the
              // proposed amount is the headline (this is what the vendor is
              // actually being asked to accept) and the original list price
              // is shown alongside as a strikethrough for context.
              Row(
                children: [
                  Text(
                    '\$${headlinePrice.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  if (proposedPrice != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      '\$${price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                  if (persons != null) ...[
                    const SizedBox(width: 12),
                    const Icon(Icons.people_outline_rounded,
                        size: 14, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      '$persons guests',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
              // Accept/Decline for pending
              if (isVendor && status == 'pending') ...[
                const SizedBox(height: 10),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: onDecline,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Decline',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: onAccept,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            gradient: AppGradients.primary,
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Accept',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final (Color bg, Color fg) = switch (status) {
      'pending' => (
        AppColors.warning.withValues(alpha: 0.15),
        AppColors.warning,
      ),
      'confirmed' => (
        AppColors.success.withValues(alpha: 0.15),
        AppColors.success,
      ),
      'completed' => (
        AppColors.primary.withValues(alpha: 0.15),
        AppColors.primary,
      ),
      'cancelled' => (
        AppColors.error.withValues(alpha: 0.15),
        AppColors.error,
      ),
      _ => (AppColors.glassFill, AppColors.textMuted),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        status[0].toUpperCase() + status.substring(1),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class _BookingImage extends StatelessWidget {
  final String listingId;
  final String listingType;
  final Timestamp? eventDate;

  const _BookingImage({
    required this.listingId,
    required this.listingType,
    this.eventDate,
  });

  @override
  Widget build(BuildContext context) {
    final collection = switch (listingType) {
      'venue' => 'venues',
      'catering' => 'caterings',
      'decoration' => 'decorations',
      _ => 'venues',
    };

    return FutureBuilder<DocumentSnapshot>(
      future: listingId.isNotEmpty
          ? FirebaseFirestore.instance
              .collection(collection)
              .doc(listingId)
              .get()
          : null,
      builder: (context, snapshot) {
        String? imageUrl;
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          final images = List<String>.from(data['image_urls'] ?? []);
          if (images.isNotEmpty) imageUrl = images.first;
        }

        return Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.sm),
              child: imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      width: double.infinity,
                      height: 130,
                      memCacheHeight: 260,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(height: 130, color: AppColors.surface),
                      errorWidget: (_, __, ___) => Container(
                        height: 130,
                        color: AppColors.surface,
                        child: const Icon(Icons.storefront_rounded,
                            color: AppColors.textMuted, size: 32),
                      ),
                    )
                  : Container(
                      width: double.infinity,
                      height: 130,
                      color: AppColors.surface,
                      child: const Icon(Icons.storefront_rounded,
                          color: AppColors.textMuted, size: 32),
                    ),
            ),
            // Scrim
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.sm),
                child: const DecoratedBox(
                  decoration:
                      BoxDecoration(gradient: AppGradients.imageScrimBottom),
                ),
              ),
            ),
            // Date badge
            if (eventDate != null)
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                    border: Border.all(color: AppColors.glassBorderSubtle),
                  ),
                  child: Column(
                    children: [
                      Text(
                        eventDate!.toDate().day.toString(),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          height: 1,
                        ),
                      ),
                      ShaderMask(
                        shaderCallback: (bounds) =>
                            AppGradients.primary.createShader(bounds),
                        child: Text(
                          DateFormat('MMM')
                              .format(eventDate!.toDate())
                              .toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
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
        );
      },
    );
  }
}

class _BookingEventName extends StatelessWidget {
  final String eventId;

  const _BookingEventName({required this.eventId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }
        final data = snapshot.data!.data() as Map<String, dynamic>;
        final name = data['name'] ?? '';
        if (name.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              const Icon(Icons.event_outlined,
                  size: 13, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  name,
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
        );
      },
    );
  }
}
