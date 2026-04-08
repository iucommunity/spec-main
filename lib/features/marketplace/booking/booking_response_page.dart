import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart' hide Card;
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

class BookingResponsePage extends StatefulWidget {
  final String bookingId;

  const BookingResponsePage({super.key, required this.bookingId});

  @override
  State<BookingResponsePage> createState() => _BookingResponsePageState();
}

class _BookingResponsePageState extends State<BookingResponsePage> {
  late final Stream<DocumentSnapshot> _bookingStream;
  Map<String, dynamic>? _event;
  UserModel? _vendor;
  bool _loadingExtras = true;
  bool _paying = false;
  bool _disagreeWithPrice = false;
  final TextEditingController _customPriceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _bookingStream = FirebaseFirestore.instance
        .collection('bookings')
        .doc(widget.bookingId)
        .snapshots();
  }

  @override
  void dispose() {
    _customPriceController.dispose();
    super.dispose();
  }

  Future<void> _loadExtras(Map<String, dynamic> booking) async {
    if (!_loadingExtras) return;
    try {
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
          _event = eventData;
          _vendor = vendor;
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
        title: 'Booking Response',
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

          // Load extras on first data
          if (_loadingExtras) {
            _loadExtras(booking);
          }

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 16,
                  children: [
                    _buildStatusCard(booking),
                    if (booking['status'] == 'confirmed')
                      _buildPaymentWidget(booking),
                    if (booking['vendor_message'] != null &&
                        (booking['vendor_message'] as String).isNotEmpty)
                      _buildVendorMessageSection(booking),
                    _buildBookingInfoSection(booking),
                    if (_event != null) _buildEventSection(),
                    if (_vendor != null) _buildVendorSection(),
                  ],
                ),
              ),
              if (_paying)
                Container(
                  color: Colors.black.withValues(alpha: 0.3),
                  child: const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatusCard(Map<String, dynamic> booking) {
    final status = booking['status'] ?? 'pending';
    final isConfirmed = status == 'confirmed';
    final isCompleted = status == 'completed';
    final isCancelled = status == 'cancelled';

    final (Color bg, Color fg, IconData icon, String label) = isCompleted
        ? (
            AppColors.primary.withValues(alpha: 0.12),
            AppColors.primary,
            Icons.check_circle_rounded,
            'Booking Completed',
          )
        : isConfirmed
            ? (
                AppColors.success.withValues(alpha: 0.12),
                AppColors.success,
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

  Widget _buildPaymentWidget(Map<String, dynamic> booking) {
    final price = (booking['price'] ?? 0).toDouble();

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Row(
            spacing: 10,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: const Icon(Icons.payment_rounded,
                    size: 20, color: AppColors.warning),
              ),
              const Expanded(
                child: Text(
                  'Payment Required',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const Text(
            'Your booking has been confirmed by the vendor. '
            'Please complete the payment within 7 days to finalize your booking.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Amount Due',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '\$${price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() => _disagreeWithPrice = !_disagreeWithPrice);
            },
            child: Row(
              spacing: 10,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: _disagreeWithPrice ? AppColors.primary : Colors.transparent,
                    border: Border.all(
                      color: _disagreeWithPrice ? AppColors.primary : AppColors.textMuted,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: _disagreeWithPrice
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : null,
                ),
                const Expanded(
                  child: Text(
                    'Disagree with price',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_disagreeWithPrice) ...[
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: TextField(
                controller: _customPriceController,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText: 'Propose your price',
                  hintStyle: const TextStyle(color: AppColors.textMuted),
                  border: InputBorder.none,
                  prefixText: '\$ ',
                  prefixStyle: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: () => _submitCustomPrice(booking),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: AppColors.primary),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'Submit Custom Price',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
          if (!_disagreeWithPrice)
            GestureDetector(
              onTap: _paying ? null : () => _handlePayment(booking),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: AppGradients.primary,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  boxShadow: AppEffects.glowShadow,
                ),
                alignment: Alignment.center,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 8,
                  children: [
                    Icon(Icons.lock_rounded, size: 18, color: Colors.white),
                    Text(
                      'Pay Now',
                      style: TextStyle(
                        fontSize: 16,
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
    );
  }

  Future<void> _submitCustomPrice(Map<String, dynamic> booking) async {
    final customPrice = double.tryParse(_customPriceController.text);
    if (customPrice == null || customPrice <= 0) {
      AppHelper.showAlert(
        context: context,
        content: 'Please enter a valid price',
      );
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(widget.bookingId)
          .update({
            'proposed_price': customPrice,
            'disagree_with_price': true,
            'price_negotiation_date': FieldValue.serverTimestamp(),
          });

      if (mounted) {
        AppHelper.showAlert(
          context: context,
          content: 'Your proposed price has been sent to the vendor',
        );
        setState(() {
          _disagreeWithPrice = false;
          _customPriceController.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
          context: context,
          content: 'Failed to submit custom price',
        );
      }
    }
  }

  Future<void> _handlePayment(Map<String, dynamic> booking) async {
    setState(() => _paying = true);
    try {
      // Get payment sheet parameters
      final paymentData = await VendorService.getBookingPaymentSheet(
        bookingId: widget.bookingId,
      );

      if (paymentData['clientSecret'] == null ||
          paymentData['customer'] == null ||
          paymentData['ephemeralKey'] == null) {
        throw Exception('Invalid payment data from server');
      }

      // Initialize payment sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: paymentData['clientSecret'],
          customerId: paymentData['customer'],
          customerEphemeralKeySecret: paymentData['ephemeralKey'],
          merchantDisplayName: 'SpectraVen',
          allowsDelayedPaymentMethods: false,
          // applePay: const PaymentSheetApplePay(
          //   merchantCountryCode: 'US',
          // ),
          // googlePay: const PaymentSheetGooglePay(
          //   merchantCountryCode: 'US',
          //   currencyCode: 'USD',
          //   testEnv: true,
          // ),
          style: ThemeMode.dark,
        ),
      );
      await Future.delayed(const Duration(milliseconds: 500));
      // Present payment sheet
      try {
        await Stripe.instance.presentPaymentSheet();
      } on StripeException {
        // User cancelled
        if (mounted) setState(() => _paying = false);
        return;
      }

      // Payment succeeded — mark booking as completed
      await VendorService.completeBookingPayment(
        bookingId: widget.bookingId,
      );

      if (mounted) {
        setState(() => _paying = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _paying = false);
        AppHelper.showAlert(
          context: context,
          content: 'Payment failed. Please try again.',
        );
      }
    }
  }

  Widget _buildVendorMessageSection(Map<String, dynamic> booking) {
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
            booking['vendor_message'],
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

  Widget _buildBookingInfoSection(Map<String, dynamic> booking) {
    final price = (booking['price'] ?? 0).toDouble();
    final persons = booking['persons'] as int?;
    final listingTitle = booking['listing_title'] ?? '';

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
            style:
                const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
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
                memCacheHeight: 320,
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
