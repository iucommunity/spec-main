import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:timeago_flutter/timeago_flutter.dart';

class MyBookingsPage extends StatelessWidget {
  final _anim = ListAnimationTracker();
  MyBookingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.me?.uid;
    if (uid == null) {
      return const AppScaffold(
        body: Center(child: Text('Not logged in')),
      );
    }

    final query = FirebaseFirestore.instance
        .collection('bookings')
        .where('customer_id', isEqualTo: uid)
        .orderBy('created_at', descending: true);

    return AppScaffold(
      appBar: GlassAppBar(
        title: 'My Bookings',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        top: false,
        child: FirestoreListView.separated(
          query: query,
          padding: const EdgeInsets.all(20),
          loadingBuilder: (context) => const LoadingOverlay(),
          errorBuilder: (context, obj, trace) =>
              const NoDataWidget(text: 'No bookings yet'),
          emptyBuilder: (context) =>
              const NoDataWidget(text: 'No bookings yet'),
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, snapshot) =>
              _anim.wrap(_BookingListItem(doc: snapshot)),
        ),
      ),
    );
  }
}

class _BookingListItem extends StatelessWidget {
  final QueryDocumentSnapshot doc;

  const _BookingListItem({required this.doc});

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final title = data['listing_title'] ?? 'Booking';
    final status = data['status'] ?? 'pending';
    final price = (data['price'] ?? 0).toDouble();
    final createdAt = data['created_at'] as Timestamp?;
    final eventId = data['event_id'] as String?;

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

    return GestureDetector(
      onTap: () => context.push('/bookings/response/${doc.id}'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.glassFillLight,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Row(
          children: [
            _ServiceImageWidget(
              listingId: data['listing_id'] as String?,
              listingType: data['listing_type'] as String?,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '\$${price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primary,
                        ),
                      ),
                      if (createdAt != null) ...[
                        const SizedBox(width: 12),
                        Timeago(
                          builder: (context, value) => Text(
                            value,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                          date: createdAt.toDate(),
                        ),
                      ],
                    ],
                  ),
                  if (eventId != null) ...[
                    const SizedBox(height: 6),
                    _EventStatusWidget(eventId: eventId),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text(
                status == 'cancelled'
                    ? 'Declined'
                    : status[0].toUpperCase() + status.substring(1),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceImageWidget extends StatelessWidget {
  final String? listingId;
  final String? listingType;

  const _ServiceImageWidget({this.listingId, this.listingType});

  static const _typeToCollection = {
    'venue': 'venues',
    'catering': 'caterings',
    'decoration': 'decorations',
  };

  @override
  Widget build(BuildContext context) {
    final collection = _typeToCollection[listingType];
    if (listingId == null || collection == null) return _fallback();

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection(collection)
          .doc(listingId)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          final images = List<String>.from(data?['image_urls'] ?? []);
          if (images.isNotEmpty) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.sm),
              child: CachedNetworkImage(
                imageUrl: images.first,
                width: 44,
                height: 44,
                memCacheHeight: 88,
                memCacheWidth: 88,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => _fallback(),
              ),
            );
          }
        }
        return _fallback();
      },
    );
  }

  static Widget _fallback() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        gradient: AppGradients.primary,
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: const Icon(Icons.storefront_rounded,
          color: Colors.white, size: 22),
    );
  }
}

class _EventStatusWidget extends StatelessWidget {
  final String eventId;

  const _EventStatusWidget({required this.eventId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        if (!snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>?;
        final eventStatus = data?['status'] ?? 'pending';

        final (Color bg, Color fg) = switch (eventStatus) {
          'active' => (
            AppColors.success.withValues(alpha: 0.15),
            AppColors.success,
          ),
          'cancelled' => (
            AppColors.error.withValues(alpha: 0.15),
            AppColors.error,
          ),
          'completed' => (
            AppColors.primary.withValues(alpha: 0.15),
            AppColors.primary,
          ),
          _ => (AppColors.glassFill, AppColors.textMuted),
        };

        return Text(
          'Event: ${eventStatus[0].toUpperCase()}${eventStatus.substring(1)}',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: fg,
          ),
        );
      },
    );
  }
}
