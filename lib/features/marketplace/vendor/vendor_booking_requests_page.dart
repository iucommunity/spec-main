import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/connectivity_service.dart';
import 'package:spectraven/core/services/vendor_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:timeago_flutter/timeago_flutter.dart';

class VendorBookingRequestsPage extends StatefulWidget {
  final int initialTab;
  const VendorBookingRequestsPage({super.key, this.initialTab = 0});

  @override
  State<VendorBookingRequestsPage> createState() =>
      _VendorBookingRequestsPageState();
}

class _VendorBookingRequestsPageState extends State<VendorBookingRequestsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _uid = AuthService.me?.uid ?? '';

  static const _tabs = ['pending', 'confirmed', 'cancelled'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Booking Requests',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  gradient: AppGradients.primary,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  boxShadow: AppEffects.glowShadow,
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                splashFactory: NoSplash.splashFactory,
                overlayColor: WidgetStateProperty.all(Colors.transparent),
                padding: const EdgeInsets.all(3),
                tabs: [
                  _buildTab('Pending', 'pending'),
                  const Tab(text: 'Confirmed'),
                  const Tab(text: 'Cancelled'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children:
                  _tabs.map((status) => _buildBookingList(status)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String label, String status) {
    return Tab(
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('vendor_id', isEqualTo: _uid)
            .where('status', isEqualTo: status)
            .snapshots(),
        builder: (context, snapshot) {
          final count = snapshot.data?.docs.length ?? 0;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label),
              if (count > 0) ...[
                const SizedBox(width: 6),
                Container(
                  width: count > 9 ? null : 18,
                  height: 18,
                  padding: EdgeInsets.symmetric(
                    horizontal: count > 9 ? 5 : 0,
                  ),
                  decoration: count > 9
                      ? BoxDecoration(
                          color: AppColors.badge,
                          borderRadius: BorderRadius.circular(9),
                        )
                      : const BoxDecoration(
                          color: AppColors.badge,
                          shape: BoxShape.circle,
                        ),
                  child: Center(
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildBookingList(String status) {
    final anim = ListAnimationTracker();
    final query = FirebaseFirestore.instance
        .collection('bookings')
        .where('vendor_id', isEqualTo: _uid)
        .where('status', isEqualTo: status)
        .orderBy('created_at', descending: true);

    return SafeArea(
      top: false,
      child: FirestoreListView.separated(
        query: query,
        padding: const EdgeInsets.all(20),
        loadingBuilder: (context) => const LoadingOverlay(),
        errorBuilder: (context, obj, trace) =>
            NoDataWidget(text: 'No $status bookings'),
        emptyBuilder: (context) =>
            NoDataWidget(text: 'No $status bookings'),
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, snapshot) {
          final data = snapshot.data();
          return anim.wrap(_buildBookingTile(data, snapshot.id, status));
        },
      ),
    );
  }

  Widget _buildBookingTile(
      Map<String, dynamic> data, String bookingId, String status) {
    final title = data['listing_title'] ?? 'Booking';
    final price = (data['price'] ?? 0).toDouble();
    final createdAt = data['created_at'] as Timestamp?;
    final eventDate = data['event_date'] as Timestamp?;

    final (Color bg, Color fg) = switch (status) {
      'pending' => (
        AppColors.warning.withValues(alpha: 0.15),
        AppColors.warning,
      ),
      'confirmed' => (
        AppColors.success.withValues(alpha: 0.15),
        AppColors.success,
      ),
      'cancelled' => (
        AppColors.error.withValues(alpha: 0.15),
        AppColors.error,
      ),
      _ => (AppColors.glassFill, AppColors.textMuted),
    };

    return GestureDetector(
      onTap: () =>
          context.push('/marketplace/vendor/booking/$bookingId'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.glassFillLight,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                          if (eventDate != null) ...[
                            const SizedBox(width: 12),
                            const Icon(Icons.event_outlined,
                                size: 13, color: AppColors.textMuted),
                            const SizedBox(width: 4),
                            Text(
                              '${eventDate.toDate().day}/${eventDate.toDate().month}/${eventDate.toDate().year}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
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
            // Accept/Decline for pending bookings
            if (status == 'pending') ...[
              const SizedBox(height: 12),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _showResponseDialog(bookingId, false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(AppRadii.sm),
                          border:
                              Border.all(color: AppColors.glassBorder),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'Decline',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _showResponseDialog(bookingId, true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          gradient: AppGradients.primary,
                          borderRadius:
                              BorderRadius.circular(AppRadii.sm),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'Accept',
                          style: TextStyle(
                            fontSize: 13,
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
    );
  }

  void _showResponseDialog(String bookingId, bool accept) {
    final messageController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
        title: Text(
          accept ? 'Accept Booking' : 'Decline Booking',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(
              accept
                  ? 'Send a message to the event organizer (optional).'
                  : 'Let the organizer know why you\'re declining (optional).',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            CupertinoTextField(
              controller: messageController,
              placeholder: 'Write a message...',
              maxLines: 3,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
              placeholderStyle: const TextStyle(
                fontSize: 14,
                color: AppColors.textMuted,
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(color: AppColors.glassBorder),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _respondBooking(bookingId, accept, messageController.text.trim());
            },
            child: Text(
              'OK',
              style: TextStyle(
                color: accept ? AppColors.primary : AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _respondBooking(String bookingId, bool accept, String message) async {
    if (!ConnectivityService.checkAndAlert(context)) return;
    AppHelper.setShowLoading(true);
    try {
      await VendorService.respondToBooking(
        bookingId: bookingId,
        accept: accept,
        message: message.isNotEmpty ? message : null,
      );
      AppHelper.setShowLoading(false);
      if (mounted) {
        AppHelper.showAlert(
          context: context,
          content: accept ? 'Booking accepted!' : 'Booking declined.',
        );
      }
    } catch (e) {
      AppHelper.setShowLoading(false);
      if (mounted) {
        AppHelper.showAlert(
          context: context,
          content: 'Failed to respond to booking. Please try again.',
        );
      }
    }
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
