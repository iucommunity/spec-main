import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/expandable_text.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/core/models/user_model.dart';
import 'package:spectraven/core/services/vendor_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/design/widgets/glass_card.dart';

class BookingDetailPage extends StatefulWidget {
  final String bookingId;

  const BookingDetailPage({super.key, required this.bookingId});

  @override
  State<BookingDetailPage> createState() => _BookingDetailPageState();
}

class _BookingDetailPageState extends State<BookingDetailPage> {
  late final Stream<DocumentSnapshot> _bookingStream;
  Map<String, dynamic>? _event;
  UserModel? _organizer;
  bool _loadingExtras = true;
  bool _responding = false;

  @override
  void initState() {
    super.initState();
    _bookingStream = FirebaseFirestore.instance
        .collection('bookings')
        .doc(widget.bookingId)
        .snapshots();
  }

  Future<void> _loadExtras(Map<String, dynamic> booking) async {
    if (!_loadingExtras) return;
    try {
      final eventId = booking['event_id'] as String?;
      final customerId = booking['customer_id'] as String?;

      Map<String, dynamic>? eventData;
      UserModel? organizer;

      if (eventId != null) {
        final eventDoc = await FirebaseFirestore.instance
            .collection('events')
            .doc(eventId)
            .get();
        if (eventDoc.exists) eventData = eventDoc.data();
      }

      if (customerId != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(customerId)
            .get();
        if (userDoc.exists) {
          organizer = UserModel.fromJson(
              userDoc.data() as Map<String, dynamic>, userDoc.id);
        }
      }

      if (mounted) {
        setState(() {
          _event = eventData;
          _organizer = organizer;
          _loadingExtras = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingExtras = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: GlassAppBar(
        title: 'Booking Details',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _bookingStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
                child: Text('Booking not found',
                    style: TextStyle(color: AppColors.textMuted)));
          }

          final booking = snapshot.data!.data() as Map<String, dynamic>;

          if (_loadingExtras) {
            _loadExtras(booking);
          }

          return _buildContent(booking);
        },
      ),
    );
  }

  Widget _buildContent(Map<String, dynamic> booking) {
    final status = booking['status'] ?? 'pending';
    final isPending = status == 'pending';

    return Stack(
      children: [
        Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                // Event image + info
                if (_event != null) _buildEventSection(),

                // Organizer
                if (_organizer != null) _buildOrganizerSection(),

                // Booking details
                _buildBookingInfoSection(booking),

                // Organizer's message
                if (booking['notes'] != null &&
                    (booking['notes'] as String).isNotEmpty)
                  _buildMessageSection(booking),
              ],
            ),
          ),
        ),
        // Accept / Decline buttons
        if (isPending)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: SafeArea(
              top: false,
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _responding
                          ? null
                          : () => _showResponseDialog(false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadii.md),
                          border: Border.all(color: AppColors.glassBorder),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'Decline',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: _responding
                          ? null
                          : () => _showResponseDialog(true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          gradient: AppGradients.primary,
                          borderRadius: BorderRadius.circular(AppRadii.md),
                          boxShadow: AppEffects.glowShadow,
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'Accept',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
        if (_responding)
          Container(
            color: Colors.black.withValues(alpha: 0.3),
            child: const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
      ],
    );
  }

  Widget _buildEventSection() {
    final event = _event!;
    final images = List<String>.from(event['image_urls'] ?? []);
    final name = event['name'] ?? 'Untitled Event';
    final description = event['description'] ?? '';
    final start = event['start'] as Timestamp?;
    final end = event['end'] as Timestamp?;

    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (images.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppRadii.card),
                topRight: Radius.circular(AppRadii.card),
              ),
              child: CachedNetworkImage(
                imageUrl: images.first,
                width: double.infinity,
                height: 180,
                memCacheHeight: 360,
                fit: BoxFit.cover,
                placeholder: (_, __) =>
                    Container(height: 180, color: AppColors.surface),
                errorWidget: (_, __, ___) => Container(
                  height: 180,
                  color: AppColors.surface,
                  child: const Icon(Icons.event,
                      color: AppColors.textMuted, size: 40),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (start != null)
                  Row(
                    spacing: 6,
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          size: 14, color: AppColors.textMuted),
                      Text(
                        _formatDateRange(start, end),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                if (description.isNotEmpty)
                  ExpandableText(
                    text: description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrganizerSection() {
    final organizer = _organizer!;
    return GestureDetector(
      onTap: () => context.push('/browse_profile/${organizer.id}'),
      behavior: HitTestBehavior.translucent,
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          spacing: 14,
          children: [
            AvatarWidget(
              avatarUrl: organizer.avatarUrl,
              name: organizer.firstName,
              radius: 22,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    '${organizer.firstName} ${organizer.lastName}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Text(
                    'Event Organizer',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingInfoSection(Map<String, dynamic> booking) {
    final price = (booking['price'] ?? 0).toDouble();
    // Firestore stores whole numbers as `int` and decimals as `double`, so a
    // strict `as double?` cast crashes when the stored value happened to be
    // a round number (e.g. 900 vs 900.0). Cast through `num?` and convert.
    final proposedPrice = (booking['proposed_price'] as num?)?.toDouble();
    final persons = (booking['persons'] as num?)?.toInt();
    // Always compute the displayed payout from the price the vendor is
    // ACTUALLY being asked to accept (proposed when present, list price
    // otherwise). The stored `vendor_payout` field is only updated when
    // the vendor accepts the request, so for pending requests it reflects
    // the original list price — which is wrong when the customer
    // counter-offered. Computing on the fly here gives the right number
    // immediately, even on legacy bookings written before the backend fix.
    const commissionRate = 0.05; // Mirrors COMMISSION_RATE in functions/src/vendor.js
    final effectivePrice = proposedPrice ?? price;
    final vendorPayout = effectivePrice * (1 - commissionRate);
    final status = booking['status'] ?? 'pending';
    final listingTitle = booking['listing_title'] ?? '';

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

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Booking Info',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
          _infoRow('Service', listingTitle),
          if (proposedPrice != null) ...[
            _infoRow('Service Price', '\$${price.toStringAsFixed(2)}'),
            // Highlight what the customer is actually offering with a
            // standout badge so the vendor sees it at a glance.
            _highlightBadge(
              icon: Icons.handshake_outlined,
              label:
                  'Customer Proposed \$${proposedPrice.toStringAsFixed(2)}',
              bg: AppColors.warning.withValues(alpha: 0.15),
              fg: AppColors.warning,
            ),
          ] else
            _infoRow('Total Price', '\$${price.toStringAsFixed(2)}'),
          // Vendor payout — also highlighted so it's the second thing the
          // vendor's eye lands on after the agreed price.
          _highlightBadge(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Your Payout \$${vendorPayout.toStringAsFixed(2)}',
            bg: AppColors.success.withValues(alpha: 0.15),
            fg: AppColors.success,
          ),
          if (persons != null) _infoRow('Guests', '$persons'),
          if (status == 'confirmed')
            _infoRow('Payment', 'Awaiting organizer payment'),
          if (status == 'completed')
            _infoRow(
              'Payout',
              (booking['payout_status'] ?? 'pending') == 'transferred'
                  ? 'Transferred'
                  : 'After event ends',
            ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13, color: AppColors.textSecondary)),
        Text(value,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
      ],
    );
  }

  /// Tinted full-width badge used to make key money figures (customer's
  /// counter-offer, vendor's payout) instantly visible at a glance, instead
  /// of blending into the rest of the info rows.
  Widget _highlightBadge({
    required IconData icon,
    required String label,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageSection(Map<String, dynamic> booking) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const Text(
            'Organizer\'s Message',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            booking['notes'],
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  void _showResponseDialog(bool accept) {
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
              _respondToBooking(accept, messageController.text.trim());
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

  Future<void> _respondToBooking(bool accept, String message) async {
    setState(() => _responding = true);
    try {
      await VendorService.respondToBooking(
        bookingId: widget.bookingId,
        accept: accept,
        message: message.isNotEmpty ? message : null,
      );
      if (mounted) {
        if (!accept) {
          context.pop();
        } else {
          setState(() => _responding = false);
        }
      }
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
          context: context,
          content: 'Failed to respond. Please try again.',
        );
        setState(() => _responding = false);
      }
    }
  }

  String _formatDateRange(Timestamp start, Timestamp? end) {
    final s = start.toDate();
    final startStr = DateFormat('MMM d, yyyy h:mm a').format(s);
    if (end == null) return startStr;
    final e = end.toDate();
    if (s.year == e.year && s.month == e.month && s.day == e.day) {
      return '$startStr - ${DateFormat('h:mm a').format(e)}';
    }
    return '$startStr - ${DateFormat('MMM d, yyyy h:mm a').format(e)}';
  }
}
