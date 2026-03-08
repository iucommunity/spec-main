import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:timeago_flutter/timeago_flutter.dart';

class VendorAllBookingsPage extends StatelessWidget {
  final _anim = ListAnimationTracker();
  VendorAllBookingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.me?.uid ?? '';
    final query = FirebaseFirestore.instance
        .collection('bookings')
        .where('vendor_id', isEqualTo: uid)
        .where('status', whereIn: ['pending', 'confirmed'])
        .orderBy('created_at', descending: true);

    return AppScaffold(
      appBar: GlassAppBar(
        title: 'All Bookings',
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
              const NoDataWidget(text: 'No bookings'),
          emptyBuilder: (context) =>
              const NoDataWidget(text: 'No bookings'),
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, snapshot) {
            final data = snapshot.data();
            final title = data['listing_title'] ?? 'Booking';
            final status = data['status'] ?? 'pending';
            final price = (data['price'] ?? 0).toDouble();
            final createdAt = data['created_at'] as Timestamp?;

            final (Color bg, Color fg) = switch (status) {
              'pending' => (
                AppColors.warning.withValues(alpha: 0.15),
                AppColors.warning,
              ),
              'confirmed' => (
                AppColors.success.withValues(alpha: 0.15),
                AppColors.success,
              ),
              _ => (AppColors.glassFill, AppColors.textMuted),
            };

            return _anim.wrap(GestureDetector(
              onTap: () => context.push(
                '/marketplace/vendor/booking/${snapshot.id}',
              ),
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
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: AppGradients.primary,
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                      ),
                      child: const Icon(Icons.storefront_rounded,
                          color: Colors.white, size: 22),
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
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        status[0].toUpperCase() + status.substring(1),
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
            ));
          },
        ),
      ),
    );
  }
}
