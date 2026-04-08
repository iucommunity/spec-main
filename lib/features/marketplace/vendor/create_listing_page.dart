import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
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
import 'package:spectraven/design/widgets/primary_cta_button.dart';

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
  final _priceController = TextEditingController();
  final _capacityController = TextEditingController();
  final _addressController = TextEditingController();
  final _zipcodeController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  // State/City dropdowns
  List<csc.State> _states = [];
  List<csc.City> _cities = [];
  csc.State? _selectedState;
  csc.City? _selectedCity;

  final LocationService _locationService = LocationService();
  String _priceType = 'perEvent';
  String _category = 'catering';
  List<XFile> _newImages = [];
  List<String> _existingImageUrls = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Load US states by default
    csc.getStatesOfCountry('US').then((data) {
      if (mounted) {
        setState(() => _states = data);
      }
    });
    if (widget.isEditing) {
      _prefillData();
    } else {
      // Prefill phone/email from user profile for new listings
      final user = AuthService.meDetail;
      _phoneController.text = user?.phoneNumber ?? '';
      _emailController.text = user?.email ?? '';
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
    _priceController.text =
        (data['price'] ?? data['price_per_event'] ?? data['price_per_person'] ?? 0)
            .toString();
    if (data['capacity'] != null) {
      _capacityController.text = data['capacity'].toString();
    }
    _existingImageUrls = List<String>.from(data['image_urls'] ?? []);
    _addressController.text = data['address'] ?? '';
    _zipcodeController.text = data['zip_code'] ?? '';
    _phoneController.text = data['phone_number'] ?? '';
    _emailController.text = data['email'] ?? '';
    _category = data['listing_type'] ?? 'catering';

    // Match saved state ISO code to csc.State object
    final savedStateCode = data['state'] as String?;
    if (savedStateCode != null && _states.isNotEmpty) {
      final matchedStates = _states.where((s) => s.isoCode == savedStateCode).toList();
      if (matchedStates.isNotEmpty) {
        _selectedState = matchedStates.first;
        // Load cities for the selected state
        final cities = await csc.getStateCities('US', _selectedState!.isoCode);
        if (mounted) {
          setState(() => _cities = cities);
          // Match saved city name to csc.City object
          final savedCityName = data['city'] as String?;
          if (savedCityName != null) {
            final matchedCities = _cities.where((c) => c.name == savedCityName).toList();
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
    _priceController.dispose();
    _capacityController.dispose();
    _addressController.dispose();
    _zipcodeController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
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
            // Category selector (only for new listings)
            if (!widget.isEditing) ...[
              _buildLabel('Service Category'),
              _buildCategorySelector(),
            ],

            // Title
            _buildLabel('Service Title'),
            _buildTextField(_titleController, 'Title'),

            // Description
            _buildLabel('Description'),
            _buildTextField(
              _descriptionController,
              'Describe your service (max 300 chars)',
              maxLines: 4,
              maxLength: 300,
            ),

            // Service Location
            _buildLabel('Service Location'),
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
            _buildTextField(_zipcodeController, 'Zipcode'),

            // Images
            _buildLabel('Photos (5-10 images)'),
            _buildImageSection(),

            // Availability
            _buildLabel('Availability'),
            _buildTextField(
              _availabilityController,
              'e.g., Mon-Fri 9am-5pm, weekends by request',
            ),

            // Contact
            _buildLabel('Contact'),
            _buildTextField(_phoneController, 'Phone Number'),
            _buildTextField(_emailController, 'Email',
                keyboardType: TextInputType.emailAddress),

            // Links
            _buildLabel('Links (optional)'),
            _buildTextField(_websiteController, 'Website'),
            _buildTextField(_instagramController, 'Instagram'),
            _buildTextField(_tiktokController, 'TikTok / YouTube'),

            // Pricing
            const SizedBox(height: 8),
            _buildLabel('Pricing Model'),
            Row(
              spacing: 12,
              children: [
                _buildPriceTypeOption('perPerson', 'Per Person'),
                _buildPriceTypeOption('perEvent', 'Per Event'),
              ],
            ),
            _buildTextField(_priceController, 'Price (\$)',
                keyboardType: TextInputType.number),
            if (_priceType == 'perEvent')
              _buildTextField(
                _capacityController,
                'Capacity (max guests)',
                keyboardType: TextInputType.number,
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
              fontSize: 14,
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
            onTap: () =>
                setState(() => _existingImageUrls.removeAt(index)),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close,
                  size: 14, color: Colors.white),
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
              child: const Icon(Icons.close,
                  size: 14, color: Colors.white),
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
        _descriptionController.text.isEmpty ||
        _priceController.text.isEmpty) {
      AppHelper.showAlert(
        context: context,
        content: 'Please fill in title, description, and price',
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

    if (_phoneController.text.isEmpty || _emailController.text.isEmpty) {
      AppHelper.showAlert(
        context: context,
        content: 'Please fill in phone number and email',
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
            content: 'Could not find the service address. Please check and try again.',
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      if (widget.isEditing) {
        await VendorService.updateVendorListing(
          listingId: widget.listingId!,
          updates: {
            'title': _titleController.text,
            'description': _descriptionController.text,
            'image_urls': allImageUrls,
            'price_type': _priceType,
            'price': double.parse(_priceController.text),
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
            'phone_number': _phoneController.text,
            'email': _emailController.text,
          },
        );
      } else {
        await VendorService.createVendorListing(
          title: _titleController.text,
          description: _descriptionController.text,
          imageUrls: allImageUrls,
          priceType: _priceType,
          price: double.parse(_priceController.text),
          phoneNumber: _phoneController.text,
          email: _emailController.text,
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
      setState(() => _isLoading = false);
    }
  }
}
