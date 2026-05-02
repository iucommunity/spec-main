import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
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
import 'package:spectraven/design/widgets/primary_cta_button.dart';
import 'package:spectraven/features/marketplace/vendor/widget/availability_selector.dart';
import 'package:spectraven/features/marketplace/vendor/widget/price_input_field.dart';

class CreateListingPage extends StatefulWidget {
  final Map<String, dynamic>? existingListing;
  final String? listingId;
  final String? listingType;

  const CreateListingPage({
    super.key,
    this.existingListing,
    this.listingId,
    this.listingType,
  });

  bool get isEditing => existingListing != null;

  @override
  State<CreateListingPage> createState() => _CreateListingPageState();
}

class _CreateListingPageState extends State<CreateListingPage> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _availabilityController = TextEditingController();
  final _websiteController = TextEditingController();
  final _instagramController = TextEditingController();
  final _tiktokController = TextEditingController();
  // Pricing — single field used for perPerson/perEvent, both fields used for "both".
  final _pricePerPersonController = TextEditingController();
  final _pricePerEventController = TextEditingController();
  final _capacityController = TextEditingController();
  final _addressController = TextEditingController();
  final _zipcodeController = TextEditingController();

  // Service-location dropdowns.
  List<csc.State> _states = [];
  List<csc.City> _cities = [];
  csc.State? _selectedState;
  csc.City? _selectedCity;

  final LocationService _locationService = LocationService();
  // Pricing model: 'perPerson', 'perEvent', or 'both'.
  String _priceType = 'perEvent';
  String _category = 'catering';
  List<XFile> _newImages = [];
  List<String> _existingImageUrls = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    csc.getStatesOfCountry('US').then((data) {
      if (mounted) {
        setState(() => _states = data);
      }
    });
    if (widget.isEditing) {
      _prefillData();
    } else {
      // For brand-new listings, drop in a default placeholder photo so the
      // user can continue without manually picking one.
      _loadDefaultImage();
    }
  }

  /// Pre-populate the image picker with a default placeholder image so the
  /// user can submit without manually picking. They can still remove it and
  /// pick their own at any time.
  Future<void> _loadDefaultImage() async {
    try {
      const assetPath = 'assets/images/logo.png';
      final byteData = await rootBundle.load(assetPath);
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'listing_default_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
      if (mounted) {
        setState(() => _newImages.add(XFile(file.path)));
      }
    } catch (e) {
      debugPrint('Failed to load default listing image: $e');
    }
  }

  void _prefillData() async {
    final data = widget.existingListing!;
    _titleController.text = data['title'] ?? '';
    _descriptionController.text = data['description'] ?? '';
    _availabilityController.text = data['availability'] ?? '';
    _websiteController.text = data['website_url'] ?? '';
    _instagramController.text = data['instagram_url'] ?? '';
    _tiktokController.text = data['tiktok_url'] ?? '';
    _priceType = data['price_type'] ?? 'perEvent';

    // Read whichever price fields are present. Older docs may store only a
    // single `price` field; newer docs always use price_per_person /
    // price_per_event. Both must be set for the "both" pricing option.
    final pricePerPerson = data['price_per_person'];
    final pricePerEvent = data['price_per_event'];
    final legacyPrice = data['price'];
    if (pricePerPerson != null) {
      _pricePerPersonController.text = pricePerPerson.toString();
    } else if (_priceType == 'perPerson' && legacyPrice != null) {
      _pricePerPersonController.text = legacyPrice.toString();
    }
    if (pricePerEvent != null) {
      _pricePerEventController.text = pricePerEvent.toString();
    } else if (_priceType == 'perEvent' && legacyPrice != null) {
      _pricePerEventController.text = legacyPrice.toString();
    }

    if (data['capacity'] != null) {
      _capacityController.text = data['capacity'].toString();
    }
    _existingImageUrls = List<String>.from(data['image_urls'] ?? []);
    _addressController.text = data['address'] ?? '';
    _zipcodeController.text = data['zip_code'] ?? '';
    _category = data['listing_type'] ?? 'catering';

    // Match saved state ISO code to csc.State object
    final savedStateCode = data['state'] as String?;
    if (savedStateCode != null && _states.isNotEmpty) {
      final matchedStates =
          _states.where((s) => s.isoCode == savedStateCode).toList();
      if (matchedStates.isNotEmpty) {
        _selectedState = matchedStates.first;
        final cities =
            await csc.getStateCities('US', _selectedState!.isoCode);
        if (mounted) {
          setState(() => _cities = cities);
          final savedCityName = data['city'] as String?;
          if (savedCityName != null) {
            final matchedCities =
                _cities.where((c) => c.name == savedCityName).toList();
            if (matchedCities.isNotEmpty) {
              _selectedCity = matchedCities.first;
              if (mounted) setState(() {});
            }
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _availabilityController.dispose();
    _websiteController.dispose();
    _instagramController.dispose();
    _tiktokController.dispose();
    _pricePerPersonController.dispose();
    _pricePerEventController.dispose();
    _capacityController.dispose();
    _addressController.dispose();
    _zipcodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: GlassAppBar(
        title: widget.isEditing ? 'Edit Service' : 'New Service',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            // Mirrors the Catalog step of vendor onboarding: business
            // contact info is read straight from the user's profile and is
            // NOT collected again on this page.

            // Category selector (only for new listings — existing listings
            // can't change category).
            if (!widget.isEditing) ...[
              _buildLabel('Service Category'),
              _buildCategorySelector(),
              const Text(
                'All your listings will be in this category.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 8),
              const Divider(color: AppColors.glassBorder, height: 1),
              const SizedBox(height: 8),
            ],

            const Text(
              'Listing Details',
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

            // Service Location — pick state/city first, then enter the
            // specific street so the address sits below the broader region.
            _buildLabel('Service Location'),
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
            _buildTextField(_addressController, 'Street Address'),
            _buildTextField(_zipcodeController, 'Zipcode'),

            // Photos.
            _buildLabel('Photos (5-10 images)'),
            _buildImageSection(),

            // Tap-to-select availability — replaces the free-text field.
            AvailabilitySelector(
              initialValue: _availabilityController.text,
              onChanged: (v) => _availabilityController.text = v,
            ),
            _buildTextField(_websiteController, 'Website (optional)'),
            _buildTextField(_instagramController, 'Instagram (optional)'),
            _buildTextField(_tiktokController, 'TikTok/YouTube (optional)'),

            // Pricing.
            const SizedBox(height: 8),
            _buildLabel('Pricing Model'),
            Row(
              spacing: 12,
              children: [
                _buildPriceTypeOption('perPerson', 'Per Person'),
                _buildPriceTypeOption('perEvent', 'Per Event'),
                _buildPriceTypeOption('both', 'Both'),
              ],
            ),
            // PriceInputField blocks non-numeric characters at keystroke
            // level and outlines red if any invalid char slips in.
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
                placeholder: 'Capacity (max guests, optional)',
                allowDecimal: false,
              ),

            const SizedBox(height: 16),
            PrimaryCTAButton(
              text: widget.isEditing ? 'Save Changes' : 'Create Service',
              isLoading: _isLoading,
              onPressed: _onSubmit,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
    );
  }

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
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color:
                  isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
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

  // ===== Image Section =====
  Widget _buildImageSection() {
    final totalImages = _existingImageUrls.length + _newImages.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (totalImages > 0)
          SizedBox(
            height: 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: totalImages + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index < _existingImageUrls.length) {
                  return _buildExistingImage(index);
                } else if (index < totalImages) {
                  final newIndex = index - _existingImageUrls.length;
                  return _buildNewImage(newIndex);
                }
                return _buildAddButton();
              },
            ),
          )
        else
          _buildAddButton(),
      ],
    );
  }

  Widget _buildExistingImage(int index) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          child: CachedNetworkImage(
            imageUrl: _existingImageUrls[index],
            width: 100,
            height: 100,
            memCacheHeight: 200,
            memCacheWidth: 200,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: () => setState(() => _existingImageUrls.removeAt(index)),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNewImage(int index) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          child: Image.file(
            File(_newImages[index].path),
            width: 100,
            height: 100,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: () => setState(() => _newImages.removeAt(index)),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAddButton() {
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
        _newImages.addAll(picked);
        final total = _existingImageUrls.length + _newImages.length;
        if (total > 10) {
          _newImages =
              _newImages.sublist(0, 10 - _existingImageUrls.length);
        }
      });
    }
  }

  // ===== Submit =====
  Future<void> _onSubmit() async {
    if (_titleController.text.isEmpty ||
        _descriptionController.text.isEmpty) {
      AppHelper.showAlert(
        context: context,
        content: 'Please fill in title and description',
      );
      return;
    }

    // Pricing validation depends on the selected model.
    final pricePerPerson = double.tryParse(_pricePerPersonController.text);
    final pricePerEvent = double.tryParse(_pricePerEventController.text);
    if (_priceType == 'perPerson' &&
        (pricePerPerson == null || pricePerPerson <= 0)) {
      AppHelper.showAlert(
        context: context,
        content: 'Please enter a valid per-person price',
      );
      return;
    }
    if (_priceType == 'perEvent' &&
        (pricePerEvent == null || pricePerEvent <= 0)) {
      AppHelper.showAlert(
        context: context,
        content: 'Please enter a valid per-event price',
      );
      return;
    }
    if (_priceType == 'both' &&
        ((pricePerPerson == null || pricePerPerson <= 0) ||
            (pricePerEvent == null || pricePerEvent <= 0))) {
      AppHelper.showAlert(
        context: context,
        content: 'Please enter both per-person and per-event prices',
      );
      return;
    }

    if (_addressController.text.isEmpty ||
        _selectedCity == null ||
        _selectedState == null ||
        _zipcodeController.text.isEmpty) {
      AppHelper.showAlert(
        context: context,
        content: 'Please fill in the service address',
      );
      return;
    }

    final user = AuthService.meDetail;
    if (user == null || user.email.isEmpty || user.phoneNumber.isEmpty) {
      AppHelper.showAlert(
        context: context,
        content: 'Your profile is incomplete — please complete it first.',
      );
      return;
    }

    final totalImages = _existingImageUrls.length + _newImages.length;
    if (totalImages == 0) {
      AppHelper.showAlert(
        context: context,
        content: 'Please add at least one photo',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Upload new images
      List<String> newUploadedUrls = [];
      if (_newImages.isNotEmpty) {
        newUploadedUrls = await FirebaseService.storeImagesAndGetUrl(
          _newImages.map((f) => f.path).toList(),
          'vendor_listings/${AuthService.me!.uid}/${DateTime.now().millisecondsSinceEpoch}',
        );
      }

      final allImageUrls = [..._existingImageUrls, ...newUploadedUrls];

      // Geocode the service address
      final serviceAddress =
          '${_addressController.text}, ${_selectedCity?.name ?? ''}, ${_selectedState?.name ?? ''} ${_zipcodeController.text}';
      final coordinates =
          await _locationService.getCoordinates(serviceAddress);
      if (coordinates == null) {
        if (mounted) {
          AppHelper.showAlert(
            context: context,
            content:
                'Could not find the service address. Please check and try again.',
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      if (widget.isEditing) {
        // For "both", send both price fields; for single-mode, only one.
        final priceUpdates = <String, dynamic>{
          'price_type': _priceType,
        };
        if (_priceType == 'perPerson' || _priceType == 'both') {
          priceUpdates['price_per_person'] = pricePerPerson;
        } else {
          priceUpdates['price_per_person'] = null;
        }
        if (_priceType == 'perEvent' || _priceType == 'both') {
          priceUpdates['price_per_event'] = pricePerEvent;
        } else {
          priceUpdates['price_per_event'] = null;
        }
        // Legacy `price` field — keep populated with whichever single price
        // applies so old views keep working. For "both", default to per-event.
        priceUpdates['price'] = _priceType == 'perPerson'
            ? pricePerPerson
            : pricePerEvent;

        await VendorService.updateVendorListing(
          listingId: widget.listingId!,
          updates: {
            'title': _titleController.text,
            'description': _descriptionController.text,
            'image_urls': allImageUrls,
            ...priceUpdates,
            'availability': _availabilityController.text,
            'capacity': _capacityController.text.isNotEmpty
                ? int.tryParse(_capacityController.text)
                : null,
            'website_url': _websiteController.text,
            'instagram_url': _instagramController.text,
            'tiktok_url': _tiktokController.text,
            'address': _addressController.text,
            'city': _selectedCity?.name ?? '',
            'state': _selectedState?.isoCode ?? '',
            'zip_code': _zipcodeController.text,
            'full_address': coordinates['full_address'],
            'latitude': coordinates['latitude'],
            'longitude': coordinates['longitude'],
            'phone_number': user.phoneNumber,
            'email': user.email,
          },
        );
      } else {
        await VendorService.createVendorListing(
          title: _titleController.text,
          description: _descriptionController.text,
          imageUrls: allImageUrls,
          priceType: _priceType,
          pricePerPerson: pricePerPerson,
          pricePerEvent: pricePerEvent,
          phoneNumber: user.phoneNumber,
          email: user.email,
          address: _addressController.text,
          city: _selectedCity?.name ?? '',
          state: _selectedState?.isoCode ?? '',
          zipCode: _zipcodeController.text,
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
          listingType: _category,
        );
      }

      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
          context: context,
          content: 'Failed to save listing. Please try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
