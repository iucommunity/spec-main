import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/expandable_text.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/core/models/user_model.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/design/widgets/glass_card.dart';

class BookingResponsePage extends StatefulWidget {
  final String bookingId;

  const BookingResponsePage({super.key, required this.bookingId});

  @override
  State<BookingResponsePage> createState() => _BookingResponsePageState();
}

class _BookingResponsePageState extends State<BookingResponsePage> {
  Map<String, dynamic>? _booking;
  Map<String, dynamic>? _event;
  UserModel? _vendor;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final bookingDoc = await FirebaseFirestore.instance
          .collection('bookings')
          .doc(widget.bookingId)
          .get();

      if (!bookingDoc.exists || !mounted) return;
      final booking = bookingDoc.data()!;

      final eventId = booking['event_id'] as String?;
      final vendorId = booking['vendor_id'] as String?;

      Map<String, dynamic>? eventData;
      UserModel? vendor;

      if (eventId != null) {
        final eventDoc = await FirebaseFirestore.instance
            .collection('events')
            .doc(eventId)
            .get();
        if (eventDoc.exists) eventData = eventDoc.data();
      }

      if (vendorId != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(vendorId)
            .get();
        if (userDoc.exists) {
          vendor = UserModel.fromJson(
              userDoc.data() as Map<String, dynamic>, userDoc.id);
        }
      }

      if (mounted) {
        setState(() {
          _booking = booking;
          _event = eventData;
          _vendor = vendor;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: GlassAppBar(
        title: 'Booking Response',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _booking == null
              ? const Center(
                  child: Text('Booking not found',
                      style: TextStyle(color: AppColors.textMuted)))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 16,
                    children: [
                      _buildStatusCard(),
                      if (_booking!['vendor_message'] != null &&
                          (_booking!['vendor_message'] as String).isNotEmpty)
                        _buildVendorMessageSection(),
                      _buildBookingInfoSection(),
                      if (_event != null) _buildEventSection(),
                      if (_vendor != null) _buildVendorSection(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildStatusCard() {
    final status = _booking!['status'] ?? 'pending';
    final isConfirmed = status == 'confirmed';
    final isCancelled = status == 'cancelled';

    final (Color bg, Color fg, IconData icon, String label) = isConfirmed
        ? (
            AppColors.primary.withValues(alpha: 0.12),
            AppColors.primary,
            Icons.check_circle_rounded,
            'Booking Confirmed',
          )
        : isCancelled
            ? (
                AppColors.error.withValues(alpha: 0.12),
                AppColors.error,
                Icons.cancel_rounded,
                'Booking Declined',
              )
            : (
                AppColors.warning.withValues(alpha: 0.12),
                AppColors.warning,
                Icons.schedule_rounded,
                'Pending',
              );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Column(
        spacing: 8,
        children: [
          Icon(icon, color: fg, size: 40),
          Text(
            label,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVendorMessageSection() {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const Text(
            'Vendor\'s Message',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            _booking!['vendor_message'],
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

  Widget _buildBookingInfoSection() {
    final price = (_booking!['price'] ?? 0).toDouble();
    final persons = _booking!['persons'] as int?;
    final listingTitle = _booking!['listing_title'] ?? '';

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          const Text(
            'Booking Info',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          _infoRow('Service', listingTitle),
          _infoRow('Total Price', '\$${price.toStringAsFixed(2)}'),
          if (persons != null) _infoRow('Guests', '$persons'),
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
                height: 160,
                fit: BoxFit.cover,
                placeholder: (_, __) =>
                    Container(height: 160, color: AppColors.surface),
                errorWidget: (_, __, ___) => Container(
                  height: 160,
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

  Widget _buildVendorSection() {
    final vendor = _vendor!;
    return GestureDetector(
      onTap: () => context.push('/browse_profile/${vendor.id}'),
      behavior: HitTestBehavior.translucent,
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          spacing: 14,
          children: [
            AvatarWidget(
              avatarUrl: vendor.avatarUrl,
              name: vendor.firstName,
              radius: 22,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    '${vendor.firstName} ${vendor.lastName}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Text(
                    'Service Provider',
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
