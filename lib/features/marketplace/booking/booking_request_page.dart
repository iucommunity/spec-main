import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/connectivity_service.dart';
import 'package:spectraven/core/services/vendor_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/design/widgets/glass_card.dart';
import 'package:spectraven/design/widgets/primary_cta_button.dart';

class BookingRequestPage extends StatefulWidget {
  final String listingId;
  final String listingType;
  final String vendorId;
  final String listingTitle;
  final double price;
  /// "perPerson", "perEvent", or "both".
  final String priceType;
  /// Set when priceType is "perPerson" or "both".
  final double? pricePerPerson;
  /// Set when priceType is "perEvent" or "both".
  final double? pricePerEvent;

  const BookingRequestPage({
    super.key,
    required this.listingId,
    required this.listingType,
    required this.vendorId,
    required this.listingTitle,
    required this.price,
    required this.priceType,
    this.pricePerPerson,
    this.pricePerEvent,
  });

  @override
  State<BookingRequestPage> createState() => _BookingRequestPageState();
}

class _BookingRequestPageState extends State<BookingRequestPage> {
  final _notesController = TextEditingController();
  final _personsController = TextEditingController();
  final _customPriceController = TextEditingController();
  bool _isLoading = false;
  bool _loadingEvents = true;
  bool _bookingSent = false;
  String? _listingImageUrl;
  bool _disagreeWithPrice = false;

  /// For listings with priceType == 'both', this tracks which option the
  /// event creator picked. Defaults to 'perEvent' so the page has a valid
  /// price + behavior on first render. Stays equal to widget.priceType when
  /// the listing only offers a single option.
  late String _selectedPriceType = widget.priceType == 'both'
      ? 'perEvent'
      : widget.priceType;

  /// Effective unit price the user is committing to — flips between
  /// pricePerPerson and pricePerEvent when the listing offers both.
  double get _effectiveUnitPrice {
    if (widget.priceType == 'both') {
      return _selectedPriceType == 'perPerson'
          ? (widget.pricePerPerson ?? widget.price)
          : (widget.pricePerEvent ?? widget.price);
    }
    return widget.price;
  }

  List<Map<String, dynamic>> _userEvents = [];
  Set<String> _bookedEventIds = {};
  Map<String, String> _bookedEventStatuses = {};
  String? _selectedEventId;
  Timestamp? _selectedEventDate;
  Timestamp? _selectedEventEndDate;

  static const _typeToCollection = {
    'venue': 'venues',
    'catering': 'caterings',
    'decoration': 'decorations',
  };

  @override
  void initState() {
    super.initState();
    _loadUserEvents();
    _loadListingImage();
  }

  Future<void> _loadListingImage() async {
    final collection = _typeToCollection[widget.listingType];
    if (collection == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection(collection)
          .doc(widget.listingId)
          .get();
      if (doc.exists && mounted) {
        final images = List<String>.from(doc.data()?['image_urls'] ?? []);
        if (images.isNotEmpty) {
          setState(() => _listingImageUrl = images.first);
        }
      }
    } catch (_) {}
  }

  Future<void> _checkExistingBookingForEvent(String eventId) async {
    final uid = AuthService.me?.uid;
    if (uid == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('bookings')
          .where('customer_id', isEqualTo: uid)
          .where('listing_id', isEqualTo: widget.listingId)
          .where('event_id', isEqualTo: eventId)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();
      if (mounted) {
        setState(() => _bookingSent = snapshot.docs.isNotEmpty);
      }
    } catch (e) {
      debugPrint('Failed to check pending booking: $e');
    }
  }

  Future<void> _loadUserEvents() async {
    final uid = AuthService.me?.uid;
    if (uid == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('events')
          .where('user_id', isEqualTo: uid)
          .where('status', isEqualTo: 'editable')
          .where('end', isGreaterThan: Timestamp.now())
          .orderBy('end')
          .limit(20)
          .get();

      if (mounted) {
        setState(() {
          _userEvents = snapshot.docs.map((doc) {
            final data = doc.data();
            final imageUrls = List<String>.from(data['image_urls'] ?? []);
            return {
              'id': doc.id,
              'title': data['name'] ?? 'Untitled Event',
              'date': data['start'] as Timestamp?,
              'end': data['end'] as Timestamp?,
              'image': imageUrls.isNotEmpty ? imageUrls.first : null,
            };
          }).toList();
          _loadingEvents = false;
        });
        _loadBookedEventIds();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingEvents = false);
      }
    }
  }

  Future<void> _loadBookedEventIds() async {
    final uid = AuthService.me?.uid;
    if (uid == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('bookings')
          .where('customer_id', isEqualTo: uid)
          .where('listing_id', isEqualTo: widget.listingId)
          .where('status', whereIn: ['pending', 'confirmed', 'completed'])
          .get();
      if (mounted) {
        setState(() {
          _bookedEventIds = {};
          _bookedEventStatuses = {};
          for (final d in snapshot.docs) {
            final data = d.data();
            final eventId = data['event_id'] as String;
            _bookedEventIds.add(eventId);
            _bookedEventStatuses[eventId] = data['status'] as String;
          }
          if (_selectedEventId != null &&
              _bookedEventIds.contains(_selectedEventId)) {
            _bookingSent = true;
          }
        });
      }
    } catch (e) {
      debugPrint('Failed to load booked event IDs: $e');
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _personsController.dispose();
    _customPriceController.dispose();
    super.dispose();
  }

  Widget _buildServiceImage() {
    if (_listingImageUrl != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        child: CachedNetworkImage(
          imageUrl: _listingImageUrl!,
          width: 44,
          height: 44,
          memCacheHeight: 88,
          memCacheWidth: 88,
          fit: BoxFit.cover,
          errorWidget: (_, __, ___) => Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: const Icon(Icons.storefront_rounded,
                color: Colors.white, size: 22),
          ),
        ),
      );
    }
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

  double get _totalPrice {
    // For 'both' listings, _selectedPriceType drives which calculation
    // applies; for single-mode listings it just mirrors widget.priceType.
    if (_selectedPriceType == 'perPerson') {
      final persons = int.tryParse(_personsController.text) ?? 1;
      return _effectiveUnitPrice * persons;
    }
    return _effectiveUnitPrice;
  }



  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: GlassAppBar(
        title: 'Book Service',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: _loadingEvents
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 16,
                      children: [
                        // Service info
                        GlassCard(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              _buildServiceImage(),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.listingTitle,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${widget.listingType[0].toUpperCase()}${widget.listingType.substring(1)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Select event
                        const Text(
                          'Select Event',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        _buildEventSelector(),

                        // For 'both' listings, let the event creator choose
                        // which pricing model they want to book under.
                        if (widget.priceType == 'both') ...[
                          const Text(
                            'Pricing Option',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          _buildPricingOptionSelector(),
                        ],

                        // Persons (if effective pricing model is perPerson)
                        if (_selectedPriceType == 'perPerson') ...[
                          const Text(
                            'Number of Guests',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          CupertinoTextField(
                            controller: _personsController,
                            placeholder: 'Number of guests',
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                            placeholderStyle: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textMuted,
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(AppRadii.sm),
                              border: Border.all(
                                  color: AppColors.glassBorder),
                            ),
                          ),
                        ],

                        // Notes
                        const Text(
                          'Notes (optional)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        CupertinoTextField(
                          controller: _notesController,
                          placeholder: 'Special requests or details...',
                          maxLines: 3,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                          placeholderStyle: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textMuted,
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            borderRadius:
                                BorderRadius.circular(AppRadii.sm),
                            border:
                                Border.all(color: AppColors.glassBorder),
                          ),
                        ),

                        // Price summary
                        const SizedBox(height: 8),
                        GlassCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            spacing: 12,
                            children: [
                              _buildPriceRow(
                                'Vendor Price',
                                '\$${_totalPrice.toStringAsFixed(2)}',
                                isBold: true,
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
                                        'Propose a different price',
                                        style: TextStyle(
                                          fontSize: 13,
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
                                  child: CupertinoTextField(
                                    controller: _customPriceController,
                                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                                    placeholder: 'Your proposed price',
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                    ),
                                    placeholderStyle: const TextStyle(color: AppColors.textMuted),
                                    prefix: const Padding(
                                      padding: EdgeInsets.only(left: 12),
                                      child: Text('\$ ', style: TextStyle(color: AppColors.textPrimary, fontSize: 14)),
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(AppRadii.sm),
                                    ),
                                  ),
                                ),
                                _buildPriceRow(
                                  'Your Proposed Price',
                                  '\$${(double.tryParse(_customPriceController.text) ?? _totalPrice).toStringAsFixed(2)}',
                                  isBold: true,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
                  child: SafeArea(
                    top: false,
                    child: PrimaryCTAButton(
                      text: _bookingSent ? 'Sent' : 'Request Booking',
                      isLoading: _isLoading,
                      onPressed: _bookingSent ? null : _onSubmit,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  String? get _selectedEventTitle {
    if (_selectedEventId == null) return null;
    final event = _userEvents.firstWhere(
      (e) => e['id'] == _selectedEventId,
      orElse: () => {},
    );
    return event['title'] as String?;
  }

  /// Two-button selector shown only when the listing offers `both` pricing
  /// models. Picking an option toggles _selectedPriceType which then drives
  /// _effectiveUnitPrice, the persons input, and total-price calculations.
  Widget _buildPricingOptionSelector() {
    Widget option(String value, String label, double? price) {
      final selected = _selectedPriceType == value;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            if (_selectedPriceType == value) return;
            setState(() => _selectedPriceType = value);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.15)
                  : AppColors.glassFill,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: Border.all(
                color:
                    selected ? AppColors.primary : AppColors.glassBorder,
              ),
            ),
            child: Column(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
                if (price != null)
                  Text(
                    '\$${price.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      spacing: 12,
      children: [
        option('perPerson', 'Per Person', widget.pricePerPerson),
        option('perEvent', 'Per Event', widget.pricePerEvent),
      ],
    );
  }

  Widget _buildEventSelector() {
    if (_userEvents.isEmpty) {
      return GlassCardLite(
        padding: const EdgeInsets.all(20),
        child: const Center(
          child: Text(
            'No events found. Create an event first.',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: _showEventPicker,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(color: AppColors.glassBorder, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _selectedEventTitle ?? 'Choose an event',
                style: TextStyle(
                  fontSize: 16,
                  color: _selectedEventId != null
                      ? AppColors.textPrimary
                      : AppColors.textMuted,
                ),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down,
                color: AppColors.icon),
          ],
        ),
      ),
    );
  }

  void _showEventPicker() {
    AppHelper.showPopup(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(width: 24),
              const Expanded(
                child: Text(
                  'Select Event',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close,
                    size: 24, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ..._userEvents.map((event) {
            final isSelected = event['id'] == _selectedEventId;
            final alreadyBooked = _bookedEventIds.contains(event['id']);
            final bookingStatus = _bookedEventStatuses[event['id']];
            final imageUrl = event['image'] as String?;

            // Badge label and color based on booking status
            String? badgeLabel;
            Color badgeColor = AppColors.primary;
            if (alreadyBooked && bookingStatus != null) {
              switch (bookingStatus) {
                case 'completed':
                  badgeLabel = 'Booked';
                  badgeColor = AppColors.primary;
                  break;
                case 'confirmed':
                  badgeLabel = 'Confirmed';
                  badgeColor = AppColors.success;
                  break;
                case 'pending':
                  badgeLabel = 'Pending';
                  badgeColor = AppColors.warning;
                  break;
              }
            }

            return GestureDetector(
              onTap: alreadyBooked
                  ? null
                  : () {
                      setState(() {
                        _selectedEventId = event['id'];
                        _selectedEventDate = event['date'] as Timestamp?;
                        _selectedEventEndDate = event['end'] as Timestamp?;
                        _bookingSent = false;
                      });
                      _checkExistingBookingForEvent(event['id']);
                      Navigator.pop(context);
                    },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : alreadyBooked
                          ? AppColors.glassFill
                          : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.glassBorder,
                  ),
                ),
                child: Row(
                  children: [
                    // Event image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.xs),
                      child: imageUrl != null
                          ? CachedNetworkImage(
                              imageUrl: imageUrl,
                              width: 44,
                              height: 44,
                              memCacheHeight: 88,
                              memCacheWidth: 88,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                width: 44, height: 44,
                                color: AppColors.surface,
                              ),
                              errorWidget: (_, __, ___) => Container(
                                width: 44, height: 44,
                                color: AppColors.surface,
                                child: const Icon(Icons.event, size: 20,
                                    color: AppColors.textMuted),
                              ),
                            )
                          : Container(
                              width: 44, height: 44,
                              color: AppColors.surface,
                              child: const Icon(Icons.event, size: 20,
                                  color: AppColors.textMuted),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        event['title'],
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: alreadyBooked
                              ? AppColors.textMuted
                              : isSelected
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (badgeLabel != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          badgeLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: badgeColor,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, String value,
      {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
            color:
                isBold ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: isBold ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Future<void> _onSubmit() async {
    if (!ConnectivityService.checkAndAlert(context)) return;
    if (_selectedEventId == null) {
      AppHelper.showAlert(
        context: context,
        content: 'Please select an event',
      );
      return;
    }

    if (_selectedPriceType == 'perPerson' &&
        (_personsController.text.isEmpty ||
            int.tryParse(_personsController.text) == null)) {
      AppHelper.showAlert(
        context: context,
        content: 'Please enter number of guests',
      );
      return;
    }

    if (_disagreeWithPrice && _customPriceController.text.isEmpty) {
      AppHelper.showAlert(
        context: context,
        content: 'Please enter your proposed price',
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final proposedPrice = _disagreeWithPrice
          ? double.tryParse(_customPriceController.text)
          : null;

      await VendorService.createBooking(
        vendorId: widget.vendorId,
        eventId: _selectedEventId!,
        listingId: widget.listingId,
        listingType: widget.listingType,
        listingTitle: widget.listingTitle,
        price: _totalPrice,
        proposedPrice: proposedPrice,
        notes: _notesController.text.isNotEmpty
            ? _notesController.text
            : null,
        eventDateSeconds: _selectedEventDate?.seconds,
        eventEndDateSeconds: _selectedEventEndDate?.seconds,
        persons: _selectedPriceType == 'perPerson'
            ? int.tryParse(_personsController.text)
            : null,
      );

      if (mounted) {
        setState(() => _bookingSent = true);
        AppHelper.showAlert(
          context: context,
          content: 'Booking request sent! The vendor will be notified.',
        );
      }
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
          context: context,
          content: 'Failed to create booking. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
