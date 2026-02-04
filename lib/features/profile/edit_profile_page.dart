import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:country_state_city/country_state_city.dart'
    as country_state_city;
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/user_service.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:flutter/cupertino.dart';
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
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text("Edit Profile"),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: onSave,
          child: Text(
            'Save',
            style: TextStyles.h5.copyWith(color: ColorConstants.primaryBlue),
          ),
        ),
      ),
      child: SafeArea(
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
          AvatarWidget(avatarUrl: avatarUrl, name: firstName, radius: 70),
          Container(
            decoration: BoxDecoration(
              color: ColorConstants.primaryBlue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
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
    AppHelper.showPopup(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          Text(
            'Choose Image Source',
            style: TextStyles.h4,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ActionButton(
              buttonText: 'Gallery',
              onPressed: () {
                _getImage(ImageSource.gallery);
                Navigator.of(context).pop();
              },
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: ActionButton(
              buttonText: 'Camera',
              onPressed: () {
                _getImage(ImageSource.camera);
                Navigator.of(context).pop();
              },
            ),
          ),
        ],
      ),
    );
  }
}
