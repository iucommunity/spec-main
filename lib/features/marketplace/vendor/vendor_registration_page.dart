import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:country_state_city/country_state_city.dart' as csc;
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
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

  // Step 1: Profile
  final _businessNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _countryController = TextEditingController();
  String _category = 'catering';

  // State/City dropdowns for profile
  List<csc.State> _states = [];
  List<csc.City> _cities = [];
  csc.State? _selectedState;
  csc.City? _selectedCity;

  // Step 2: Service Catalog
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

  // Step 3: Pricing
  String _priceType = 'perEvent';
  final _priceController = TextEditingController();
  final _capacityController = TextEditingController();

  // Step 4: Stripe
  bool _stripeVerified = false;
  bool _hasExistingStripe = false;
  StreamSubscription? _stripeListener;

  static const _stepLabels = ['Profile', 'Catalog', 'Pricing', 'Stripe', 'Go Live'];

  @override
  void initState() {
    super.initState();
    _prefillUserData();
  }

  void _prefillUserData() {
    final user = AuthService.meDetail;
    if (user != null) {
      _emailController.text = user.email;
      _phoneController.text = user.phoneNumber;
      _addressController.text = user.address;
      _countryController.text = user.country;
    }
    // Load US states by default for both profile and service dropdowns
    csc.getStatesOfCountry('US').then((data) {
      if (mounted) {
        setState(() {
          _states = data;
          _serviceStates = data;
        });
      }
    });
  }

  @override
  void dispose() {
    _stripeListener?.cancel();
    _businessNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _countryController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _serviceAddressController.dispose();
    _serviceZipcodeController.dispose();
    _availabilityController.dispose();
    _websiteController.dispose();
    _instagramController.dispose();
    _tiktokController.dispose();
    _priceController.dispose();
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
              totalSteps: 5,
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
          if (_currentStep < 3 || (_currentStep == 3 && !_hasExistingStripe && !_stripeVerified))
            Padding(
              padding: const EdgeInsets.all(24),
              child: PrimaryCTAButton(
                text: _currentStep == 3 ? 'Verify with Stripe' : 'Continue',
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
        return _buildProfileStep();
      case 1:
        return _buildCatalogStep();
      case 2:
        return _buildPricingStep();
      case 3:
        return _buildStripeStep();
      case 4:
        return _buildGoLiveStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // ===== STEP 1: Profile Setup =====
  Widget _buildProfileStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        const Text(
          'Business Details',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        _buildTextField(_businessNameController, 'Business Name'),
        _buildTextField(_emailController, 'Email'),
        _buildTextField(_phoneController, 'Phone'),
        _buildTextField(_addressController, 'Address'),
        CustomDropdown(
          label: 'STATE',
          value: _selectedState,
          options: _states.map((s) => MapEntry(s.name, s)).toList(),
          onSelected: (val) {
            setState(() {
              _selectedState = val;
              _selectedCity = null;
              _cities = [];
            });
            if (val != null) {
              csc.getStateCities('US', val.isoCode).then((data) {
                if (mounted) setState(() => _cities = data);
              });
            }
          },
        ),
        CustomDropdown(
          label: 'CITY',
          value: _selectedCity,
          options: _cities.map((c) => MapEntry(c.name, c)).toList(),
          onSelected: (val) {
            setState(() => _selectedCity = val);
          },
        ),
        _buildTextField(_countryController, 'Country'),
        const SizedBox(height: 8),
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
        const SizedBox(height: 24),
      ],
    );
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

  // ===== STEP 2: Service Catalog =====
  Widget _buildCatalogStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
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
        // Service address
        const Text(
          'Service Location',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        _buildTextField(_serviceAddressController, 'Address'),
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
        _buildTextField(
          _availabilityController,
          'Availability (e.g., Mon-Fri 9am-5pm)',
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

  // ===== STEP 3: Pricing =====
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
          ],
        ),
        _buildTextField(_priceController, 'Price (\$)', keyboardType: TextInputType.number),
        if (_priceType == 'perEvent')
          _buildTextField(
            _capacityController,
            'Capacity (max guests)',
            keyboardType: TextInputType.number,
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

  // ===== STEP 4: Stripe Verification =====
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
            onPressed: () => setState(() => _currentStep = 4),
          ),
        if (!_stripeVerified && _hasExistingStripe) ...[
          PrimaryCTAButton(
            text: 'Use Connected Stripe',
            onPressed: () => setState(() {
              _stripeVerified = true;
              _currentStep = 4;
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
        setState(() => _stripeVerified = true);
        _stripeListener?.cancel();
      }
    });
  }

  // ===== STEP 5: Go Live =====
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
                '\$${_priceController.text} ${_priceType == 'perPerson' ? '/ person' : '/ event'}',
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
        _priceController.text.isNotEmpty;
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
      case 0:
        if (_businessNameController.text.isEmpty ||
            _emailController.text.isEmpty ||
            _phoneController.text.isEmpty) {
          AppHelper.showAlert(
            context: context,
            content: 'Please fill in all required fields',
          );
          return;
        }
        setState(() => _isLoading = true);
        try {
          await VendorService.createVendorProfile(
            businessName: _businessNameController.text,
            phone: _phoneController.text,
            email: _emailController.text,
            address: _addressController.text,
            city: _selectedCity?.name ?? '',
            state: _selectedState?.isoCode ?? '',
            country: _countryController.text,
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

      case 1:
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
        setState(() => _currentStep = 2);
        break;

      case 2:
        if (_priceController.text.isEmpty) {
          AppHelper.showAlert(
            context: context,
            content: 'Please enter a price',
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
        setState(() => _currentStep = 3);
        break;

      case 3:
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

      await VendorService.createVendorListing(
        title: _titleController.text,
        description: _descriptionController.text,
        imageUrls: imageUrls,
        priceType: _priceType,
        price: double.parse(_priceController.text),
        phoneNumber: _phoneController.text,
        email: _emailController.text,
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
        context.go('/marketplace/vendor/dashboard');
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
