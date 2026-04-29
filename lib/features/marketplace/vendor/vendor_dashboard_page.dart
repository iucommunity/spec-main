import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/design/widgets/glass_card.dart';
import 'package:spectraven/features/marketplace/vendor/widget/booking_card.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:spectraven/features/marketplace/vendor/widget/listing_card.dart';

class VendorDashboardPage extends StatefulWidget {
  /// When true, the dashboard renders without its own Scaffold/AppBar so it
  /// can be embedded inside another page (e.g. the Marketplace's
  /// "My Services" tab).
  final bool embedded;

  const VendorDashboardPage({super.key, this.embedded = false});

  @override
  State<VendorDashboardPage> createState() => _VendorDashboardPageState();
}

class _VendorDashboardPageState extends State<VendorDashboardPage> {
  final _uid = AuthService.me?.uid ?? '';
  late final Stream<QuerySnapshot> _earningsStream;
  late final Stream<QuerySnapshot> _upcomingBookingsStream;
  late final Stream<QuerySnapshot> _pendingBookingsStream;
  late final Stream<QuerySnapshot> _servicesStream;

  @override
  void initState() {
    super.initState();
    _earningsStream = FirebaseFirestore.instance
        .collection('bookings')
        .where('vendor_id', isEqualTo: _uid)
        .where('status', isEqualTo: 'completed')
        .snapshots();
    _upcomingBookingsStream = FirebaseFirestore.instance
        .collection('bookings')
        .where('vendor_id', isEqualTo: _uid)
        .where('status', isEqualTo: 'completed')
        .where('event_end_date', isGreaterThanOrEqualTo: Timestamp.now())
        .orderBy('event_end_date')
        .limit(10)
        .snapshots();
    _pendingBookingsStream = FirebaseFirestore.instance
        .collection('bookings')
        .where('vendor_id', isEqualTo: _uid)
        .where('status', isEqualTo: 'pending')
        .snapshots();
    _servicesStream = FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('services')
        .orderBy('created_at', descending: true)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final content = SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEarningsSection(),
          const SizedBox(height: 28),
          _buildBookingsSection(),
          const SizedBox(height: 28),
          _buildMyServicesSection(),
          const SizedBox(height: 28),
          _buildBookingRequestsButton(),
          const SizedBox(height: 40),
        ],
      ),
    );

    // When embedded inside another page (e.g. the Marketplace's "My Services"
    // tab), skip the Scaffold + AppBar — the host page already provides them.
    if (widget.embedded) {
      return content;
    }

    return AppScaffold(
      appBar: GlassAppBar(
        title: 'Vendor Dashboard',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: content,
    );
  }

  // ===== Earnings Section =====
  Widget _buildEarningsSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: _earningsStream,
      builder: (context, snapshot) {
        double totalEarned = 0;
        double incoming = 0;

        if (snapshot.hasData) {
          for (final doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final payout = (data['vendor_payout'] ?? 0).toDouble();
            final payoutStatus = data['payout_status'] ?? 'pending';
            if (payoutStatus == 'transferred') {
              totalEarned += payout;
            } else {
              incoming += payout;
            }
          }
        }

        return Row(
          spacing: 12,
          children: [
            Expanded(
              child: _buildEarningCard(
                'Total Earned',
                '\$${totalEarned.toStringAsFixed(2)}',
                Icons.account_balance_wallet_rounded,
                AppColors.success,
              ),
            ),
            Expanded(
              child: _buildEarningCard(
                'Incoming',
                '\$${incoming.toStringAsFixed(2)}',
                Icons.arrow_downward_rounded,
                AppColors.warning,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEarningCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppGradients.primary,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        boxShadow: AppEffects.glowShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  // ===== Upcoming Bookings Section (completed bookings with future event dates) =====
  Widget _buildBookingsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Upcoming Bookings',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            GestureDetector(
              onTap: () => context.push('/marketplace/vendor/all-bookings'),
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
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: _upcomingBookingsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child:
                      CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return GlassCardLite(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.inbox_rounded,
                          size: 40,
                          color:
                              AppColors.textMuted.withValues(alpha: 0.5)),
                      const SizedBox(height: 8),
                      const Text(
                        'No upcoming bookings',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return SizedBox(
              height: 260,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 16),
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  return AnimatedListItem(
                    index: index,
                    axis: Axis.horizontal,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: BookingCard(
                        booking: data,
                        bookingId: doc.id,
                        isVendor: false,
                        onTap: () => context.push(
                          '/marketplace/vendor/booking/${doc.id}',
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  // ===== View Booking Requests Button with pending count badge =====
  Widget _buildBookingRequestsButton() {
    return StreamBuilder<QuerySnapshot>(
      stream: _pendingBookingsStream,
      builder: (context, snapshot) {
        final pendingCount = snapshot.data?.docs.length ?? 0;
        return GestureDetector(
          onTap: () => context.push('/marketplace/vendor/booking-requests'),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              boxShadow: AppEffects.glowShadow,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.inbox_rounded,
                    size: 20, color: Colors.white),
                const SizedBox(width: 10),
                const Text(
                  'View Booking Requests',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                if (pendingCount > 0) ...[
                  const SizedBox(width: 10),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: AppColors.badge,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        pendingCount > 99 ? '99+' : '$pendingCount',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // ===== My Services Section =====
  Widget _buildMyServicesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'My Services',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            GestureDetector(
              onTap: () => context.push('/marketplace/vendor/listings'),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: AppGradients.primary,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    Icon(Icons.edit_outlined, size: 14, color: Colors.white),
                    Text(
                      'Update',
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
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: _servicesStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child:
                      CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return GlassCardLite(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.storefront_rounded,
                          size: 40,
                          color:
                              AppColors.textMuted.withValues(alpha: 0.5)),
                      const SizedBox(height: 8),
                      const Text(
                        'No services yet',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Column(
              spacing: 10,
              children: docs.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final listingId = data['listing_id'] ?? doc.id;
                final listingType = data['listing_type'] ?? '';
                return _buildServiceRefCard(listingId, listingType);
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildServiceRefCard(String listingId, String listingType) {
    final collection = switch (listingType) {
      'venue' => 'venues',
      'catering' => 'caterings',
      'decoration' => 'decorations',
      _ => 'venues',
    };

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection(collection)
          .doc(listingId)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        data['listing_type'] = listingType;

        return ListingCard(
          listing: data,
          listingId: listingId,
          onTap: () => context.push(
            '/marketplace/$collection/$listingId',
          ),
        );
      },
    );
  }
}
