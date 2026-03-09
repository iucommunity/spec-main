import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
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
  final String priceType; // "perPerson" or "perEvent"

  const BookingRequestPage({
    super.key,
    required this.listingId,
    required this.listingType,
    required this.vendorId,
    required this.listingTitle,
    required this.price,
    required this.priceType,
  });

  @override
  State<BookingRequestPage> createState() => _BookingRequestPageState();
}

class _BookingRequestPageState extends State<BookingRequestPage> {
  final _notesController = TextEditingController();
  final _personsController = TextEditingController();
  bool _isLoading = false;
  bool _loadingEvents = true;
  bool _bookingSent = false;

  List<Map<String, dynamic>> _userEvents = [];
  Set<String> _bookedEventIds = {};
  String? _selectedEventId;
  Timestamp? _selectedEventDate;

  @override
  void initState() {
    super.initState();
    _loadUserEvents();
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
          .orderBy('start', descending: false)
          .limit(20)
          .get();

      if (mounted) {
        setState(() {
          _userEvents = snapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'title': data['name'] ?? 'Untitled Event',
              'date': data['start'] as Timestamp?,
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
          _bookedEventIds = snapshot.docs
              .map((d) => (d.data())['event_id'] as String)
              .toSet();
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
    super.dispose();
  }

  double get _totalPrice {
    if (widget.priceType == 'perPerson') {
      final persons = int.tryParse(_personsController.text) ?? 1;
      return widget.price * persons;
    }
    return widget.price;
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
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  gradient: AppGradients.primary,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.sm),
                                ),
                                child: const Icon(
                                    Icons.storefront_rounded,
                                    color: Colors.white,
                                    size: 22),
                              ),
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

                        // Persons (if perPerson pricing)
                        if (widget.priceType == 'perPerson') ...[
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
                            spacing: 10,
                            children: [
                              _buildPriceRow(
                                'Total',
                                '\$${_totalPrice.toStringAsFixed(2)}',
                                isBold: true,
                              ),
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
            return GestureDetector(
              onTap: alreadyBooked
                  ? null
                  : () {
                      setState(() {
                        _selectedEventId = event['id'];
                        _selectedEventDate = event['date'] as Timestamp?;
                        _bookingSent = false;
                      });
                      _checkExistingBookingForEvent(event['id']);
                      Navigator.pop(context);
                    },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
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
                    Expanded(
                      child: Text(
                        event['title'],
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: alreadyBooked
                              ? AppColors.textMuted
                              : isSelected
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (alreadyBooked)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: const Text(
                          'Booked',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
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
    if (_selectedEventId == null) {
      AppHelper.showAlert(
        context: context,
        content: 'Please select an event',
      );
      return;
    }

    if (widget.priceType == 'perPerson' &&
        (_personsController.text.isEmpty ||
            int.tryParse(_personsController.text) == null)) {
      AppHelper.showAlert(
        context: context,
        content: 'Please enter number of guests',
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await VendorService.createBooking(
        vendorId: widget.vendorId,
        eventId: _selectedEventId!,
        listingId: widget.listingId,
        listingType: widget.listingType,
        listingTitle: widget.listingTitle,
        price: _totalPrice,
        notes: _notesController.text.isNotEmpty
            ? _notesController.text
            : null,
        eventDateSeconds: _selectedEventDate?.seconds,
        persons: widget.priceType == 'perPerson'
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
