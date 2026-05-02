import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:country_state_city/country_state_city.dart' as csc;
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/firebase_service.dart';
import 'package:spectraven/core/services/location_service.dart';
import 'package:spectraven/core/services/vendor_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/design/widgets/glass_card.dart';
import 'package:spectraven/design/widgets/primary_cta_button.dart';
import 'package:spectraven/features/marketplace/vendor/widget/availability_selector.dart';
import 'package:spectraven/features/marketplace/vendor/widget/price_input_field.dart';
import 'package:spectraven/features/marketplace/vendor/widget/step_indicator.dart';
import 'package:url_launcher/url_launcher.dart';

class VendorRegistrationPage extends StatefulWidget {
  const VendorRegistrationPage({super.key});

  @override
  State<VendorRegistrationPage> createState() =>
      _VendorRegistrationPageState();
}

class _VendorRegistrationPageState extends State<VendorRegistrationPage> {
  int _currentStep = 0;
  bool _isLoading = false;

  // Vendor-specific business identity (top of Catalog step).
  // Personal contact info (email/phone/address/state/city) is reused from
  // `AuthService.meDetail` — no separate Profile step.
  final _businessNameController = TextEditingController();
  String _category = 'catering';

  // Step 0 (Catalog): Service Listing
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _serviceAddressController = TextEditingController();
  final _serviceZipcodeController = TextEditingController();

  // State/City dropdowns for service location
  List<csc.State> _serviceStates = [];
  List<csc.City> _serviceCities = [];
  csc.State? _selectedServiceState;
  csc.City? _selectedServiceCity;
  final _availabilityController = TextEditingController();
  final _websiteController = TextEditingController();
  final _instagramController = TextEditingController();
  final _tiktokController = TextEditingController();
  List<XFile> _images = [];

  final LocationService _locationService = LocationService();

  // Step 1 (Pricing). 'perPerson' | 'perEvent' | 'both'.
  String _priceType = 'perEvent';
  // Two price controllers — used together when _priceType == 'both', or
  // individually for the single-price models.
  final _pricePerPersonController = TextEditingController();
  final _pricePerEventController = TextEditingController();
  final _capacityController = TextEditingController();

  // Step 2 (Stripe)
  bool _stripeVerified = false;
  bool _hasExistingStripe = false;
  StreamSubscription? _stripeListener;

  static const _stepLabels = ['Catalog', 'Pricing', 'Stripe', 'Go Live'];

  @override
  void initState() {
    super.initState();
    _prefillUserData();
    _loadDefaultImage();
  }

  /// Pre-populate the image picker with a default placeholder image so the
  /// user can continue past the Catalog step without picking any photos.
  /// They can still remove this image and pick their own at any time.
  Future<void> _loadDefaultImage() async {
    try {
      const assetPath = 'assets/images/logo.png';
      final byteData = await rootBundle.load(assetPath);
      final tempDir = await getTemporaryDirectory();
      final fileName = 'vendor_default_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
      if (mounted) {
        setState(() => _images.add(XFile(file.path)));
      }
    } catch (e) {
      debugPrint('Failed to load default vendor image: $e');
    }
  }

  void _prefillUserData() {
    // Personal contact info (email/phone/address/state/city) is no longer
    // collected as part of vendor registration — it's read from the user's
    // profile when needed. We just preload US states for the service-location
    // dropdown on the Catalog step.
    csc.getStatesOfCountry('US').then((data) {
      if (mounted) {
        setState(() => _serviceStates = data);
      }
    });
  }

  @override
  void dispose() {
    _stripeListener?.cancel();
    _businessNameController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _serviceAddressController.dispose();
    _serviceZipcodeController.dispose();
    _availabilityController.dispose();
    _websiteController.dispose();
    _instagramController.dispose();
    _tiktokController.dispose();
    _pricePerPersonController.dispose();
    _pricePerEventController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: GlassAppBar(
        title: 'Become a Vendor',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (_currentStep > 0) {
              setState(() => _currentStep--);
            } else {
              _confirmExit();
            }
          },
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: StepIndicator(
              currentStep: _currentStep,
              totalSteps: 4,
              labels: _stepLabels,
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildCurrentStep(),
            ),
          ),
          // Step indices after removing Profile:
          //   0=Catalog, 1=Pricing, 2=Stripe, 3=Go Live.
          if (_currentStep < 2 || (_currentStep == 2 && !_hasExistingStripe && !_stripeVerified))
            Padding(
              padding: const EdgeInsets.all(24),
              child: PrimaryCTAButton(
                text: _currentStep == 2 ? 'Verify with Stripe' : 'Continue',
                isLoading: _isLoading,
                onPressed: _onContinue,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildCatalogStep();
      case 1:
        return _buildPricingStep();
      case 2:
        return _buildStripeStep();
      case 3:
        return _buildGoLiveStep();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildCategorySelector() {
    const categories = [
      ('catering', 'Catering', Icons.restaurant_rounded),
      ('venue', 'Venue', Icons.location_city_rounded),
      ('decoration', 'Decoration', Icons.palette_rounded),
    ];

    return Row(
      spacing: 12,
      children: categories.map((cat) {
        final isSelected = _category == cat.$1;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _category = cat.$1),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.15)
                    : AppColors.glassFill,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.glassBorder,
                ),
              ),
              child: Column(
                spacing: 6,
                children: [
                  Icon(
                    cat.$3,
                    size: 24,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textMuted,
                  ),
                  Text(
                    cat.$2,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ===== STEP 1: Service Catalog =====
  Widget _buildCatalogStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        const Text(
          'Business Identity',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        _buildTextField(_businessNameController, 'Business Name'),
        const Text(
          'Service Category',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        _buildCategorySelector(),
        const Text(
          'All your listings will be in this category.',
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(height: 8),
        const Divider(color: AppColors.glassBorder, height: 1),
        const SizedBox(height: 8),
        const Text(
          'Your First Listing',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        _buildTextField(_titleController, 'Service Title'),
        _buildTextField(
          _descriptionController,
          'Description (max 300 chars)',
          maxLines: 4,
          maxLength: 300,
        ),
        // Service address — state/city dropdowns go ABOVE the street input
        // so the user picks the broader location first, then fills the
        // specific street address.
        const Text(
          'Service Location',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        CustomDropdown(
          label: 'STATE',
          value: _selectedServiceState,
          options: _serviceStates.map((s) => MapEntry(s.name, s)).toList(),
          onSelected: (val) {
            setState(() {
              _selectedServiceState = val;
              _selectedServiceCity = null;
              _serviceCities = [];
            });
            if (val != null) {
              csc.getStateCities('US', val.isoCode).then((data) {
                if (mounted) setState(() => _serviceCities = data);
              });
            }
          },
        ),
        CustomDropdown(
          label: 'CITY',
          value: _selectedServiceCity,
          options: _serviceCities.map((c) => MapEntry(c.name, c)).toList(),
          onSelected: (val) {
            setState(() => _selectedServiceCity = val);
          },
        ),
        _buildTextField(_serviceAddressController, 'Street Address'),
        _buildTextField(_serviceZipcodeController, 'Zipcode'),
        // Image picker
        const Text(
          'Photos (5-10 images)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        _buildImagePicker(),
        // Tap-to-select availability — replaces the free-text input.
        AvailabilitySelector(
          initialValue: _availabilityController.text,
          onChanged: (v) => _availabilityController.text = v,
        ),
        _buildTextField(_websiteController, 'Website (optional)'),
        _buildTextField(_instagramController, 'Instagram (optional)'),
        _buildTextField(_tiktokController, 'TikTok/YouTube (optional)'),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_images.isNotEmpty)
          SizedBox(
            height: 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _images.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == _images.length) {
                  return _buildAddImageButton();
                }
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      child: Image.file(
                        File(_images[index].path),
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => setState(() => _images.removeAt(index)),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          )
        else
          _buildAddImageButton(),
      ],
    );
  }

  Widget _buildAddImageButton() {
    return GestureDetector(
      onTap: _pickImages,
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_outlined,
                size: 28, color: AppColors.textMuted),
            SizedBox(height: 4),
            Text(
              'Add Photos',
              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage();
    if (picked.isNotEmpty) {
      setState(() {
        _images.addAll(picked);
        if (_images.length > 10) _images = _images.sublist(0, 10);
      });
    }
  }

  // ===== STEP 2: Pricing =====
  Widget _buildPricingStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        const Text(
          'Pricing Details',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        // Price type toggle
        const Text(
          'Pricing Model',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        Row(
          spacing: 12,
          children: [
            _buildPriceTypeOption('perPerson', 'Per Person'),
            _buildPriceTypeOption('perEvent', 'Per Event'),
            _buildPriceTypeOption('both', 'Both'),
          ],
        ),
        // Show one or both price inputs depending on the selected model.
        // 'Both' lets a vendor expose two prices on the same listing.
        // PriceInputField rejects non-numeric chars and outlines red on
        // anything invalid that slips in (e.g. via paste).
        if (_priceType == 'perPerson' || _priceType == 'both')
          PriceInputField(
            controller: _pricePerPersonController,
            placeholder: 'Price per Person (\$)',
          ),
        if (_priceType == 'perEvent' || _priceType == 'both')
          PriceInputField(
            controller: _pricePerEventController,
            placeholder: 'Price per Event (\$)',
          ),
        if (_priceType == 'perEvent' || _priceType == 'both')
          PriceInputField(
            controller: _capacityController,
            placeholder: 'Capacity (max guests)',
            allowDecimal: false,
          ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildPriceTypeOption(String value, String label) {
    final isSelected = _priceType == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _priceType = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.15)
                : AppColors.glassFill,
            borderRadius: BorderRadius.circular(AppRadii.sm),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.glassBorder,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  // ===== STEP 3: Stripe Verification =====
  Widget _buildStripeStep() {
    return Column(
      spacing: 24,
      children: [
        const SizedBox(height: 40),
        Icon(
          _stripeVerified ? Icons.check_circle_rounded : Icons.account_balance_rounded,
          size: 64,
          color: _stripeVerified ? AppColors.success : AppColors.primary,
        ),
        Text(
          _stripeVerified ? 'Stripe Verified!' : 'Verify Your Identity',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          _stripeVerified
              ? 'Your identity has been verified. You can now go live!'
              : _hasExistingStripe
                  ? 'You already have a Stripe account connected. You can use it for your marketplace service or connect a different account.'
                  : 'We use Stripe to verify your identity and enable payouts. '
                      'You\'ll be redirected to Stripe to complete verification.',
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
          textAlign: TextAlign.center,
        ),
        if (_stripeVerified)
          PrimaryCTAButton(
            text: 'Continue',
            // Step 3 = Go Live (after the 5→4-step refactor that removed Profile).
            onPressed: () => setState(() => _currentStep = 3),
          ),
        if (!_stripeVerified && _hasExistingStripe) ...[
          PrimaryCTAButton(
            text: 'Use Connected Stripe',
            onPressed: () => setState(() {
              _stripeVerified = true;
              _currentStep = 3;
            }),
          ),
          GestureDetector(
            onTap: _launchStripeOnboarding,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.primary),
              ),
              alignment: Alignment.center,
              child: Text(
                'Connect Different Account',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _launchStripeOnboarding() async {
    setState(() => _isLoading = true);
    try {
      final url = await VendorService.getStripeOnboardingLink();
      _listenForStripeVerification();
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
          context: context,
          content: 'Failed to start Stripe verification',
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _listenForStripeVerification() {
    final uid = AuthService.me?.uid;
    if (uid == null) return;
    _stripeListener?.cancel();
    bool isFirstSnapshot = true;
    _stripeListener = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen((snapshot) {
      if (isFirstSnapshot) {
        isFirstSnapshot = false;
        return;
      }
      if (snapshot.exists &&
          snapshot.data()?['onboarding_finished'] == true &&
          mounted) {
        setState(() {
          _stripeVerified = true;
          // Auto-advance into the Go Live step as soon as Stripe verification
          // completes — otherwise the user lands on a "verified" Stripe screen
          // and has to tap Continue / the back arrow to reveal Go Live.
          _currentStep = 3;
        });
        _stripeListener?.cancel();
      }
    });
  }

  // ===== STEP 4: Go Live =====
  Widget _buildGoLiveStep() {
    return Column(
      spacing: 24,
      children: [
        const SizedBox(height: 20),
        const Icon(
          Icons.rocket_launch_rounded,
          size: 64,
          color: AppColors.primary,
        ),
        const Text(
          'Ready to Go Live!',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        // Preview card
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              if (_images.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  child: Image.file(
                    File(_images.first.path),
                    width: double.infinity,
                    height: 160,
                    fit: BoxFit.cover,
                  ),
                ),
              Text(
                _titleController.text,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                _descriptionController.text,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                _priceType == 'both'
                    ? '\$${_pricePerPersonController.text} / person   ·   \$${_pricePerEventController.text} / event'
                    : _priceType == 'perPerson'
                        ? '\$${_pricePerPersonController.text} / person'
                        : '\$${_pricePerEventController.text} / event',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        // Commission notice
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadii.sm),
            border: Border.all(
              color: AppColors.success.withValues(alpha: 0.2),
            ),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, size: 20, color: AppColors.success),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'You keep 95% of every booking. We take a 5% platform commission.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.success,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        PrimaryCTAButton(
          text: 'Go Live',
          isLoading: _isLoading,
          onPressed: _onGoLive,
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  // ===== Actions =====
  bool get _hasUnsavedData {
    return _businessNameController.text.isNotEmpty ||
        _titleController.text.isNotEmpty ||
        _descriptionController.text.isNotEmpty ||
        _images.isNotEmpty ||
        _pricePerPersonController.text.isNotEmpty ||
        _pricePerEventController.text.isNotEmpty;
  }

  void _confirmExit() {
    if (!_hasUnsavedData) {
      context.pop();
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
        title: const Text(
          'Discard Changes?',
          style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
        ),
        content: const Text(
          'You have unsaved data. Are you sure you want to leave?',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Stay', style: TextStyle(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.pop();
            },
            child: const Text('Leave', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Future<void> _onContinue() async {
    switch (_currentStep) {
      // Step 0 — Catalog: business identity + first listing details.
      // Calls createVendorProfile here using the user's existing personal
      // contact info (email/phone/address/city/state) — no separate Profile
      // step is needed.
      case 0:
        if (_businessNameController.text.isEmpty) {
          AppHelper.showAlert(
            context: context,
            content: 'Please enter a business name',
          );
          return;
        }
        if (_titleController.text.isEmpty ||
            _descriptionController.text.isEmpty ||
            _images.isEmpty) {
          AppHelper.showAlert(
            context: context,
            content: 'Please add a title, description, and at least one photo',
          );
          return;
        }
        if (_serviceAddressController.text.isEmpty ||
            _selectedServiceCity == null ||
            _selectedServiceState == null ||
            _serviceZipcodeController.text.isEmpty) {
          AppHelper.showAlert(
            context: context,
            content: 'Please fill in the service address',
          );
          return;
        }

        final user = AuthService.meDetail;
        if (user == null ||
            user.email.isEmpty ||
            user.phoneNumber.isEmpty ||
            user.address.isEmpty ||
            user.state.isEmpty ||
            (user.city ?? '').isEmpty) {
          AppHelper.showAlert(
            context: context,
            content: 'Your personal profile is incomplete. Please complete it before becoming a vendor.',
          );
          return;
        }

        setState(() => _isLoading = true);
        try {
          await VendorService.createVendorProfile(
            businessName: _businessNameController.text,
            phone: user.phoneNumber,
            email: user.email,
            address: user.address,
            city: user.city ?? '',
            state: user.state,
            country: user.country.isNotEmpty ? user.country : 'US',
            category: _category,
          );
          setState(() {
            _currentStep = 1;
            _isLoading = false;
          });
        } catch (e) {
          setState(() => _isLoading = false);
          if (mounted) {
            AppHelper.showAlert(
              context: context,
              content: 'Failed to save profile. Please try again.',
            );
          }
        }
        break;

      // Step 1 — Pricing. Validation depends on the selected model.
      case 1:
        final ppp = double.tryParse(_pricePerPersonController.text);
        final ppe = double.tryParse(_pricePerEventController.text);
        if (_priceType == 'perPerson' && (ppp == null || ppp <= 0)) {
          AppHelper.showAlert(
            context: context,
            content: 'Please enter a valid per-person price',
          );
          return;
        }
        if (_priceType == 'perEvent' && (ppe == null || ppe <= 0)) {
          AppHelper.showAlert(
            context: context,
            content: 'Please enter a valid per-event price',
          );
          return;
        }
        if (_priceType == 'both' &&
            ((ppp == null || ppp <= 0) || (ppe == null || ppe <= 0))) {
          AppHelper.showAlert(
            context: context,
            content: 'Please enter both per-person and per-event prices',
          );
          return;
        }
        // Check if user already has Stripe connected
        final uid = AuthService.me?.uid;
        if (uid != null) {
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .get();
          if (userDoc.data()?['onboarding_finished'] == true) {
            setState(() {
              _hasExistingStripe = true;
            });
          }
        }
        setState(() => _currentStep = 2);
        break;

      // Step 2 — Stripe verification.
      case 2:
        await _launchStripeOnboarding();
        break;
    }
  }

  Future<void> _onGoLive() async {
    setState(() => _isLoading = true);
    try {
      // Upload images
      final imageUrls = await FirebaseService.storeImagesAndGetUrl(
        _images.map((f) => f.path).toList(),
        'vendor_listings/${AuthService.me!.uid}/${DateTime.now().millisecondsSinceEpoch}',
      );

      if (imageUrls.isEmpty) {
        throw Exception('Failed to upload images');
      }

      // Geocode the service address
      final serviceAddress =
          '${_serviceAddressController.text}, ${_selectedServiceCity?.name ?? ''}, ${_selectedServiceState?.name ?? ''} ${_serviceZipcodeController.text}';
      final coordinates = await _locationService.getCoordinates(serviceAddress);
      if (coordinates == null) {
        if (mounted) {
          AppHelper.showAlert(
            context: context,
            content: 'Could not find the service address. Please check and try again.',
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      // Reuse the user's personal contact for the listing — vendor profile
      // has already been saved with these values in case 0 above.
      final user = AuthService.meDetail;
      // Pass dual prices when applicable; the service+cloud function pick
      // the right one based on _priceType.
      final pricePerPerson = double.tryParse(_pricePerPersonController.text);
      final pricePerEvent = double.tryParse(_pricePerEventController.text);
      await VendorService.createVendorListing(
        title: _titleController.text,
        description: _descriptionController.text,
        imageUrls: imageUrls,
        priceType: _priceType,
        pricePerPerson:
            (_priceType == 'perPerson' || _priceType == 'both') ? pricePerPerson : null,
        pricePerEvent:
            (_priceType == 'perEvent' || _priceType == 'both') ? pricePerEvent : null,
        phoneNumber: user?.phoneNumber ?? '',
        email: user?.email ?? '',
        address: _serviceAddressController.text,
        city: _selectedServiceCity?.name ?? '',
        state: _selectedServiceState?.isoCode ?? '',
        zipCode: _serviceZipcodeController.text,
        fullAddress: coordinates['full_address'] as String,
        latitude: coordinates['latitude'] as double,
        longitude: coordinates['longitude'] as double,
        availability: _availabilityController.text,
        capacity: _capacityController.text.isNotEmpty
            ? int.tryParse(_capacityController.text)
            : null,
        websiteUrl: _websiteController.text,
        instagramUrl: _instagramController.text,
        tiktokUrl: _tiktokController.text,
      );

      if (mounted) {
        // Land on the Marketplace page — the My Services tab is the default
        // and now embeds the vendor dashboard for verified vendors.
        context.go('/marketplace');
      }
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
          context: context,
          content: 'Failed to create listing. Please try again.',
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ===== Common Widgets =====
  Widget _buildTextField(
    TextEditingController controller,
    String placeholder, {
    int maxLines = 1,
    int? maxLength,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return CupertinoTextField(
      controller: controller,
      placeholder: placeholder,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboardType,
      style: const TextStyle(
        fontSize: 14,
        color: AppColors.textPrimary,
        height: 1.5,
      ),
      placeholderStyle: const TextStyle(
        fontSize: 14,
        color: AppColors.textMuted,
        height: 1.5,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(color: AppColors.glassBorder),
      ),
    );
  }
}
