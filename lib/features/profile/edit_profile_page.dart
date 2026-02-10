import 'dart:io';
import 'package:country_state_city/country_state_city.dart'
    as country_state_city;
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/core/services/user_service.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:iconly/iconly.dart';
import 'package:image_picker/image_picker.dart';

class EditProfile extends StatefulWidget {
  const EditProfile({super.key});

  @override
  _EditProfileState createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _addressController;
  late TextEditingController _address1Controller;
  late TextEditingController _zipcodeController;
  late final FocusNode focusNode;
  File? _image;
  final picker = ImagePicker();

  List<country_state_city.State> states = [];
  List<country_state_city.City> cities = [];
  country_state_city.State? selectedState;
  country_state_city.City? selectedCity;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _addressController.dispose();
    _address1Controller.dispose();
    _zipcodeController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final user = AuthService.meDetail;
    if (user != null) {
      _firstNameController = TextEditingController(text: user.firstName);
      _lastNameController = TextEditingController(text: user.lastName);
      _addressController = TextEditingController(text: user.address);
      _address1Controller = TextEditingController(text: user.address1);
      _zipcodeController = TextEditingController(text: user.zipCode);
    } else {
      _firstNameController = TextEditingController();
      _lastNameController = TextEditingController();
      _addressController = TextEditingController();
      _address1Controller = TextEditingController();
      _zipcodeController = TextEditingController();
    }
    focusNode = FocusNode();
    init();
  }

  init() async {
    try {
      final user = AuthService.meDetail;
      if (user == null) return;
      states = await country_state_city.getStatesOfCountry(user.country);
      if (user.state.isNotEmpty) {
        selectedState = states.firstWhere(
          (state) => state.isoCode == user.state,
          orElse: () => states.first,
        );
        cities = await country_state_city.getStateCities(
            user.country, selectedState!.isoCode);
        if (user.city != null && user.city!.isNotEmpty) {
          selectedCity = cities.firstWhere(
            (city) => city.name == user.city,
            orElse: () => cities.isNotEmpty ? cities.first : cities.first,
          );
        }
      }
      if (!mounted) return;
      setState(() {});
    } catch (e) {
      print(e);
    }
  }

  Future<void> _getImage(ImageSource source) async {
    final pickedFile = await picker.pickImage(source: source);

    setState(() {
      if (pickedFile != null) {
        _image = File(pickedFile.path);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.background),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: GlassAppBar(
          title: "Edit Profile",
          actions: [
            TextButton(
              onPressed: onSave,
              child: const Text(
                'Save',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              spacing: 24,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildAvatarEdit(),
                MyInput(
                  label: 'First Name',
                  controller: _firstNameController,
                ),
                MyInput(
                  label: 'Last Name',
                  controller: _lastNameController,
                ),
                CustomDropdown(
                  onSelected: (val) {
                    setState(() {
                      selectedState = val;
                      selectedCity = null;
                    });
                    try {
                      final user = AuthService.meDetail;
                      if (user != null) {
                        country_state_city
                            .getStateCities(user.country, selectedState!.isoCode)
                            .then((data) {
                          setState(() {
                            cities = data;
                          });
                        });
                      }
                    } catch (e) {
                      print(e);
                    }
                  },
                  value: selectedState,
                  placeholder: 'State',
                  label: 'State',
                  options:
                      states.map((state) => MapEntry(state.name, state)).toList(),
                ),
                CustomDropdown(
                  onSelected: (val) {
                    setState(() {
                      selectedCity = val;
                    });
                  },
                  placeholder: 'City',
                  label: 'City',
                  value: selectedCity,
                  options:
                      cities.map((city) => MapEntry(city.name, city)).toList(),
                ),
                MyInput(
                  label: 'Street Address',
                  controller: _addressController,
                ),
                MyInput(
                  label: 'Address Line 2',
                  optional: true,
                  controller: _address1Controller,
                ),
                MyInput(
                  label: 'Zip Code',
                  controller: _zipcodeController,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarEdit() {
    final user = AuthService.meDetail;
    final avatarUrl = user?.avatarUrl ?? '';
    final firstName = user?.firstName ?? '';
    return Center(
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          if (_image != null)
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.glassBorderBlue,
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x304A7DFF),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 70,
                backgroundColor: AppColors.secondary,
                backgroundImage: FileImage(_image!),
              ),
            )
          else
            AvatarWidget(avatarUrl: avatarUrl, name: firstName, radius: 70),
          Container(
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.background, width: 2),
              boxShadow: AppEffects.glowShadow,
            ),
            child: IconButton(
              icon: const Icon(IconlyLight.edit, color: Colors.white),
              onPressed: () => _showImageSourceDialog(),
            ),
          ),
        ],
      ),
    );
  }

  onSave() async {
    if (_firstNameController.text.isEmpty ||
        _lastNameController.text.isEmpty ||
        _addressController.text.isEmpty ||
        selectedCity == null ||
        _zipcodeController.text.isEmpty ||
        selectedState == null) {
      AppHelper.showAlert(context: context, content: 'Enter all data');
      return;
    }
    AppHelper.setShowLoading(true);
    try {
      final user = AuthService.meDetail;
      await UserService.updateUserProfile(
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        newImage: _image,
        address: _addressController.text,
        address1: _address1Controller.text,
        city: selectedCity?.name,
        state: selectedState!.isoCode,
        zipCode: _zipcodeController.text,
        currentAvatarUrl: user?.avatarUrl ?? '',
      );
      context.pop();
    } catch (e) {
      AppHelper.showAlert(
          context: context, content: 'Failed to Update Profile');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.xxl),
            border: Border.all(color: AppColors.glassBorder),
            boxShadow: AppEffects.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Choose Image Source',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _buildSourceOption(
                      icon: IconlyLight.image,
                      label: 'Gallery',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _getImage(ImageSource.gallery);
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildSourceOption(
                      icon: IconlyLight.camera,
                      label: 'Camera',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _getImage(ImageSource.camera);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSourceOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(AppRadii.md),
                boxShadow: AppEffects.glowShadow,
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
