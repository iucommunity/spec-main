import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/common/widgets/dismissible_guide.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';

class TicketsBookingsPage extends StatefulWidget {
  const TicketsBookingsPage({super.key});

  @override
  State<TicketsBookingsPage> createState() => _TicketsBookingsPageState();
}

class _TicketsBookingsPageState extends State<TicketsBookingsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title moved to CustomNavBar (top header bar).
                Container(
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
                    tabs: const [
                      Tab(text: 'Tickets'),
                      Tab(text: 'Bookings'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                _TicketsTab(),
                _BookingsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Tickets Tab ───────────────────────────────────────────────

class _TicketsTab extends StatefulWidget {
  const _TicketsTab();

  @override
  State<_TicketsTab> createState() => _TicketsTabState();
}

class _TicketsTabState extends State<_TicketsTab>
    with AutomaticKeepAliveClientMixin {
  final _anim = ListAnimationTracker();

  // Order by event start descending so most recent come first
  Query<Map<String, dynamic>> get _query {
    final uid = AuthService.me?.uid;
    if (uid == null) {
      throw Exception('User not authenticated');
    }
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tickets')
        .where('user_id', isEqualTo: uid)
        .orderBy('event.start', descending: true);
  }

  @override
  bool get wantKeepAlive => true;

  String _formatDateRange(Map<String, dynamic> event) {
    final start = event['start'] as Timestamp?;
    final end = event['end'] as Timestamp?;
    if (start == null) return '';
    final startDt = start.toDate();
    final startStr = DateFormat('dd MMM yyyy hh:mm a').format(startDt);
    if (end == null) return startStr;
    final endDt = end.toDate();
    // Same day — only show end time
    if (startDt.year == endDt.year &&
        startDt.month == endDt.month &&
        startDt.day == endDt.day) {
      return '$startStr – ${DateFormat('hh:mm a').format(endDt)}';
    }
    return '$startStr – ${DateFormat('dd MMM yyyy hh:mm a').format(endDt)}';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // Wrap the FirestoreListView in horizontal padding so the empty-state
    // DismissibleGuide stays inside the page margins (matches My Events).
    // The list itself keeps its own vertical padding.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: FirestoreListView.separated(
      query: _query,
      padding: const EdgeInsets.symmetric(vertical: 8).copyWith(bottom: 20),
      loadingBuilder: (context) => const LoadingOverlay(),
      errorBuilder: (context, obj, trace) =>
          const NoDataWidget(text: 'No tickets yet'),
      emptyBuilder: (context) => Column(
        children: [
          const DismissibleGuide(
            storageKey: 'guide_tickets',
            icon: Icons.confirmation_num_outlined,
            title: 'Your Tickets',
            description:
                'When you purchase tickets for events, they\'ll appear here. Browse events to find something you\'d like to attend and grab your ticket.',
          ),
          const Expanded(
            child: NoDataWidget(text: 'No tickets yet'),
          ),
        ],
      ),
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, snapshot) {
        final ticket = snapshot.data();
        final event = ticket['event'] as Map<String, dynamic>? ?? {};
        final imageUrl = event['image_url'] as String? ?? '';
        final dateRange = _formatDateRange(event);

        // Derive ticket status from ticket data.
        //
        // Priority order (top wins):
        //   1. Refund Pending — if a refund attempt failed, that's the most
        //      actionable state and should outrank everything.
        //   2. Past — once the event has ended OR been cancelled / finished,
        //      no future attendance is possible, so a previously verified
        //      ("Used") ticket should also flip to "Past". A ticket left
        //      stuck on "Used" after the event was cancelled was the
        //      reported bug.
        //   3. Used — ticket was QR-verified at the door but the event is
        //      still ongoing.
        //   4. Upcoming — purchased, event hasn't started yet.
        final bool used = ticket['used'] == true;
        final String? refundStatus = ticket['refund_status'] as String?;
        final Timestamp? eventEnd = event['end'] as Timestamp?;
        final String? eventStatus = event['status'] as String?;
        final bool isPast = (eventEnd != null &&
                eventEnd.toDate().isBefore(DateTime.now())) ||
            eventStatus == 'cancelled' ||
            eventStatus == 'finished' ||
            eventStatus == 'payout_pending';

        final (Color badgeBg, Color badgeFg, String badgeLabel) =
            refundStatus == 'failed'
                ? (
                    AppColors.warning.withValues(alpha: 0.15),
                    AppColors.warning,
                    'Refund Pending',
                  )
                : isPast
                    ? (
                        AppColors.error.withValues(alpha: 0.15),
                        AppColors.error,
                        'Past',
                      )
                    : used
                        ? (
                            AppColors.primary.withValues(alpha: 0.15),
                            AppColors.primary,
                            'Used',
                          )
                        : (
                            AppColors.success.withValues(alpha: 0.15),
                            AppColors.success,
                            'Upcoming',
                          );

        return _anim.wrap(
          GestureDetector(
            onTap: () => context.push('/tickets/${snapshot.id}'),
            behavior: HitTestBehavior.opaque,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.glassBorder),
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                spacing: 16,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    child: imageUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            width: 80,
                            height: 80,
                            memCacheHeight: 160,
                            memCacheWidth: 160,
                            fit: BoxFit.cover,
                            errorWidget: (context, url, error) => Container(
                              width: 80,
                              height: 80,
                              color: AppColors.surface,
                              child: const Icon(IconlyLight.image,
                                  color: AppColors.textMuted),
                            ),
                          )
                        : Container(
                            width: 80,
                            height: 80,
                            color: AppColors.surface,
                            child: const Icon(IconlyLight.image,
                                color: AppColors.textMuted),
                          ),
                  ),
                  Expanded(
                    child: Column(
                      spacing: 6,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                event['name'] as String? ?? 'Event',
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius:
                                    BorderRadius.circular(AppRadii.pill),
                              ),
                              child: Text(
                                badgeLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: badgeFg,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          spacing: 6,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(IconlyLight.calendar,
                                size: 16, color: AppColors.textMuted),
                            Expanded(
                              child: Text(
                                dateRange,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          spacing: 6,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(IconlyLight.location,
                                size: 16, color: AppColors.textMuted),
                            Expanded(
                              child: Text(
                                (event['venue_title'] as String?)
                                            ?.isNotEmpty ==
                                        true
                                    ? event['venue_title']
                                    : 'Not Set',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(IconlyLight.arrow_right_2,
                      color: AppColors.textMuted, size: 18),
                ],
              ),
            ),
          ),
        );
      },
    ),
    );
  }
}

// ─── Bookings Tab ──────────────────────────────────────────────

class _BookingsTab extends StatefulWidget {
  const _BookingsTab();

  @override
  State<_BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends State<_BookingsTab>
    with AutomaticKeepAliveClientMixin {
  final _anim = ListAnimationTracker();

  Query<Map<String, dynamic>> get _query {
    final uid = AuthService.me?.uid;
    if (uid == null) {
      throw Exception('User not authenticated');
    }
    return FirebaseFirestore.instance
        .collection('bookings')
        .where('customer_id', isEqualTo: uid)
        .orderBy('created_at', descending: true);
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // Same horizontal-padding wrap as the Tickets tab so the empty-state
    // DismissibleGuide stays inside the page margins.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: FirestoreListView.separated(
        query: _query,
        padding: const EdgeInsets.symmetric(vertical: 8).copyWith(bottom: 20),
        loadingBuilder: (context) => const LoadingOverlay(),
        errorBuilder: (context, obj, trace) =>
            const NoDataWidget(text: 'No bookings yet'),
        emptyBuilder: (context) => Column(
          children: [
            const DismissibleGuide(
              storageKey: 'guide_bookings',
              icon: Icons.shopping_bag_outlined,
              title: 'Your Bookings',
              description:
                  'Bookings you make for catering, decorations, or venues from the Marketplace will show up here. Track their status and manage your orders.',
            ),
            const Expanded(
              child: NoDataWidget(text: 'No bookings yet'),
            ),
          ],
        ),
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        // ✅ ValueKey on doc.id so Flutter creates fresh state when a new
        // booking is added at the top of the list. Without this key, the
        // existing _BookingListItem state (with previously-fetched event
        // info) gets reused for the wrong doc, leaving items showing
        // mismatched event/listing details.
        itemBuilder: (context, snapshot) => _anim.wrap(
          _BookingListItem(
            key: ValueKey(snapshot.id),
            doc: snapshot,
          ),
        ),
      ),
    );
  }
}

class _BookingListItem extends StatefulWidget {
  final QueryDocumentSnapshot doc;
  const _BookingListItem({super.key, required this.doc});

  @override
  State<_BookingListItem> createState() => _BookingListItemState();
}

class _BookingListItemState extends State<_BookingListItem> {
  String? _listingImageUrl;
  String? _eventName;
  Timestamp? _eventStart;
  Timestamp? _eventEnd;
  String? _eventStatus;
  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    final data = widget.doc.data() as Map<String, dynamic>;
    final listingId = data['listing_id'] as String?;
    final listingType = data['listing_type'] as String?;
    final eventId = data['event_id'] as String?;

    // Fetch listing image
    if (listingId != null && listingType != null) {
      final collection = switch (listingType) {
        'catering' => 'caterings',
        'decoration' => 'decorations',
        'venue' => 'venues',
        _ => null,
      };
      if (collection != null) {
        final listingDoc = await FirebaseFirestore.instance
            .collection(collection)
            .doc(listingId)
            .get();
        if (listingDoc.exists) {
          final listingData = listingDoc.data()!;
          final images =
              List<String>.from(listingData['image_urls'] ?? []);
          if (images.isNotEmpty && mounted) {
            setState(() => _listingImageUrl = images.first);
          }
        }
      }
    }

    // Fetch event details
    if (eventId != null) {
      final eventDoc = await FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .get();
      if (eventDoc.exists && mounted) {
        final eventData = eventDoc.data()!;
        setState(() {
          _eventName = eventData['name'] as String?;
          _eventStart = eventData['start'] as Timestamp?;
          _eventEnd = eventData['end'] as Timestamp?;
          _eventStatus = eventData['status'] as String?;
        });
      }
    }

  }

  String _formatDateRange() {
    if (_eventStart == null) return '';
    final startDt = _eventStart!.toDate();
    final startStr = DateFormat('dd MMM yyyy hh:mm a').format(startDt);
    if (_eventEnd == null) return startStr;
    final endDt = _eventEnd!.toDate();
    if (startDt.year == endDt.year &&
        startDt.month == endDt.month &&
        startDt.day == endDt.day) {
      return '$startStr – ${DateFormat('hh:mm a').format(endDt)}';
    }
    return '$startStr – ${DateFormat('dd MMM yyyy hh:mm a').format(endDt)}';
  }

  (Color, Color, String) _getStatusBadge() {
    if (_eventStatus == null) {
      return (AppColors.glassFill, AppColors.textMuted, 'Unknown');
    }

    // Check if event is live (status is editable and start time is in the past)
    final isLive = _eventStatus == 'editable' &&
        _eventStart != null &&
        _eventStart!.toDate().isBefore(DateTime.now());

    if (isLive) {
      return (
        AppColors.primary.withValues(alpha: 0.15),
        AppColors.primary,
        'Live',
      );
    }

    return switch (_eventStatus) {
      'editable' => (
        AppColors.success.withValues(alpha: 0.15),
        AppColors.success,
        'Upcoming',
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
      _ => (AppColors.glassFill, AppColors.textMuted, _eventStatus ?? 'Unknown'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.doc.data() as Map<String, dynamic>;
    final title = data['listing_title'] ?? 'Booking';
    final status = data['status'] ?? 'pending';
    // Payout status only applies when the booking is completed. Vendor
    // payouts run async after completion, so the customer should see
    // "Pay Pending" or "Paid Out" alongside the Completed badge.
    final payoutStatus = data['payout_status'] as String?;
    final price = (data['price'] ?? 0).toDouble();
    // If the customer counter-offered, the card should show the proposed
    // amount (what they're actually paying / will pay) — not the original
    // list price.
    final proposedPrice = (data['proposed_price'] as num?)?.toDouble();
    final headlinePrice = proposedPrice ?? price;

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
      onTap: () => context.push('/bookings/response/${widget.doc.id}'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.glassFillLight,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.glassBorder),
        ),
        // Fixed-size square image (matching the Ticket card and event cards)
        // so the photo's aspect ratio displays correctly instead of being
        // stretched to whatever height the right column happens to need.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.sm),
              child: _listingImageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: _listingImageUrl!,
                      width: 80,
                      height: 80,
                      memCacheWidth: 160,
                      memCacheHeight: 160,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => _placeholderIcon(),
                    )
                  : _placeholderIcon(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                    // Service title + status badge(s).
                    // For completed bookings we also show the payout status
                    // (Paid Out / Pay Pending) immediately to the LEFT of
                    // the Completed pill.
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (status == 'completed' && payoutStatus != null) ...[
                          const SizedBox(width: 8),
                          _buildPayoutBadge(payoutStatus),
                        ],
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius:
                                BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            status == 'cancelled'
                                ? 'Declined'
                                : status[0].toUpperCase() +
                                    status.substring(1),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: fg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Price — when a counter-offer was made, the customer
                    // sees the proposed (actual) amount as the headline
                    // with the original list price struck through next to it.
                    Row(
                      children: [
                        Text(
                          '\$${headlinePrice.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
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
                      ],
                    ),
                    // Event name
                    if (_eventName != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        spacing: 6,
                        children: [
                          const Icon(IconlyLight.calendar,
                              size: 14, color: AppColors.textMuted),
                          Expanded(
                            child: Text(
                              _eventName!,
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
                    // Event date
                    if (_eventStart != null) ...[
                      const SizedBox(height: 2),
                      Padding(
                        padding: const EdgeInsets.only(left: 20),
                        child: Text(
                          _formatDateRange(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    // Event status
                    if (_eventStatus != null) ...[
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.only(left: 20),
                        child: Builder(
                          builder: (context) {
                            final (bg, fg, label) = _getStatusBadge();
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius:
                                    BorderRadius.circular(AppRadii.pill),
                              ),
                              child: Text(
                                'Event: $label',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: fg,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
    );
  }

  /// Pill-shaped payout-status badge shown next to the Completed badge.
  /// Possible values come from the cloud functions (vendor.js / schedules.js):
  /// 'pending' (payout not yet sent), 'transferred' (paid out to vendor),
  /// 'refunded' (event cancelled, customer refunded).
  Widget _buildPayoutBadge(String payoutStatus) {
    final (Color bg, Color fg, String label) = switch (payoutStatus) {
      'transferred' => (
        AppColors.success.withValues(alpha: 0.15),
        AppColors.success,
        'Paid Out',
      ),
      'pending' => (
        AppColors.warning.withValues(alpha: 0.15),
        AppColors.warning,
        'Pay Pending',
      ),
      'refunded' => (
        AppColors.error.withValues(alpha: 0.15),
        AppColors.error,
        'Refunded',
      ),
      _ => (
        AppColors.glassFill,
        AppColors.textMuted,
        payoutStatus,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
    );
  }

  Widget _placeholderIcon() {
    return Container(
      width: 72,
      constraints: const BoxConstraints(minHeight: 56),
      decoration: BoxDecoration(
        gradient: AppGradients.primary,
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: const Icon(Icons.storefront_rounded,
          color: Colors.white, size: 22),
    );
  }
}
