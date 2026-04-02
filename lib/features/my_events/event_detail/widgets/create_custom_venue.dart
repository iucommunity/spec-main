import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:country_state_city/country_state_city.dart'
    as country_state_city;
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/models/custom_venue_model.dart';
import 'package:spectraven/core/services/custom_venue_service.dart';
import 'package:spectraven/core/services/location_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:flutter/material.dart';

class CustomVenueInfoWidget extends StatefulWidget {
  const CustomVenueInfoWidget({super.key, this.onAdd, this.customVenueId = ''});
  final String customVenueId;
  final Function(CustomVenueModel)? onAdd;

  @override
  _CustomVenueInfoWidgetState createState() => _CustomVenueInfoWidgetState();
}

class _CustomVenueInfoWidgetState extends State<CustomVenueInfoWidget> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController address1Controller = TextEditingController();
  final TextEditingController zipController = TextEditingController();
  final LocationService _locationService = LocationService();

  List<country_state_city.State> states = [];
  List<country_state_city.City> cities = [];
  country_state_city.State? selectedState;
  country_state_city.City? selectedCity;
  bool isUploading = false;
  @override
  void dispose() {
    nameController.dispose();
    addressController.dispose();
    address1Controller.dispose();
    zipController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    try {
      country_state_city.getStatesOfCountry('US').then((data) {
        if (!mounted) return;
        setState(() {
          states = data;
        });
      });
    } catch (e) {
      debugPrint('States load error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(spacing: 20, children: [
      Stack(
        children: [
          const SizedBox(
              width: double.infinity,
              child: Text(
                'Custom Venue',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary),
              )),
          Positioned(
              right: 0,
              top: 0,
              child: IconButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(
                  Icons.close,
                  size: 22,
                  color: AppColors.textMuted,
                ),
              )),
        ],
      ),
      MyInput(label: 'Venue Name', controller: nameController),
      CustomDropdown(
          onSelected: (val) {
            setState(() {
              selectedState = val;
              selectedCity = null;
            });
            try {
              country_state_city
                  .getStateCities('US', selectedState!.isoCode)
                  .then((data) {
                setState(() {
                  cities = data;
                });
              });
            } catch (e) {
              debugPrint('Cities load error: $e');
            }
          },
          value: selectedState,
          placeholder: 'State',
          label: 'State',
          options: states.map((state) => MapEntry(state.name, state)).toList()),
      CustomDropdown(
          onSelected: (val) {
            setState(() {
              selectedCity = val;
            });
          },
          placeholder: 'City',
          label: 'City',
          value: selectedCity,
          options: cities.map((city) => MapEntry(city.name, city)).toList()),
      MyInput(label: 'Street Address', controller: addressController),
      MyInput(
          label: 'Address Line 2',
          optional: true,
          controller: address1Controller),
      MyInput(label: 'Zip Code', controller: zipController),
      MyButton(
          isDoingAction: isUploading,
          buttonText: 'Add',
          onPressed: () async {
            setState(() {
              isUploading = true;
            });

            if (addressController.text.isEmpty ||
                selectedCity == null ||
                selectedState == null ||
                nameController.text.isEmpty ||
                zipController.text.isEmpty) {
              AppHelper.showAlert(
                  context: context,
                  content: 'Kindly provide the necessary details.');
              setState(() {
                isUploading = false;
              });
              return;
            }
            AppHelper.setShowLoading(true);
            try {
              String fullAddress =
                  '${addressController.text}${address1Controller.text.isEmpty ? '' : ', ${address1Controller.text}'}, ${selectedCity?.name ?? ''}, ${selectedState?.name} ${zipController.text}, US';
              final coordinates =
                  await _locationService.getCoordinates(fullAddress);
              if (coordinates == null) {
                AppHelper.showAlert(
                    context: context, content: 'No such address');
                setState(() {
                  isUploading = false;
                });
                return;
              }
              final data = jsonDecode(jsonEncode(
                  await CustomVenueService.addCustomVenue(
                      nameController.text,
                      addressController.text,
                      address1Controller.text,
                      selectedCity!.name,
                      selectedState!.isoCode,
                      zipController.text,
                      coordinates['latitude'],
                      coordinates['longitude'],
                      fullAddress)));

              data['data']['created_at'] = Timestamp.fromMicrosecondsSinceEpoch(
                  (data['data']['created_at']['_nanoseconds'] / 1000 +
                          data['data']['created_at']['_seconds'] * 1e6)
                      .toInt());
              Navigator.pop(
                  context, CustomVenueModel.fromMap(data['data'], data['id']));
            } catch (e) {
              debugPrint('Custom venue creation error: $e');
              AppHelper.showAlert(
                  context: context, content: 'Failed to add a custom venue');
            } finally {
              AppHelper.setShowLoading(false);
              setState(() {
                isUploading = false;
              });
            }
          })
    ]);
  }
}
