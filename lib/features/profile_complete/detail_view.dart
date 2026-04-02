import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/new/custom_phone_field.dart';
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/core/models/user_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/location_service.dart';
import 'package:spectraven/core/services/push_notification_service.dart';
import 'package:spectraven/core/services/user_service.dart';
import 'package:country_state_city/country_state_city.dart'
    as country_state_city;
import 'package:intl_phone_field/phone_number.dart';
part 'detail_mixin.dart';

class ProfileCompletePage extends StatefulWidget {
  const ProfileCompletePage({super.key});

  @override
  State<ProfileCompletePage> createState() => _ProfileCompletePageState();
}

class _ProfileCompletePageState extends State<ProfileCompletePage>
    with DetailMixin {
  @override
  Widget build(context) {
    return GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: AppScaffold(
                appBar: const GlassAppBar(
                  title: "Complete Profile",
                  automaticallyImplyLeading: false,
                ),
                body: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(spacing: 16, children: [
                      MyInput(
                          label: 'FIRST NAME',
                          controller: firstNameController),
                      MyInput(
                          label: 'LAST NAME',
                          controller: lastNameController),
                      CustomPhoneField(
                          label: "PHONE NUMBER",
                          onCountryChanged: (country) {
                            setState(() {
                              selectedState = null;
                              selectedCity = null;
                              selectedCountry = country.name;
                              selectedCountryCode = country.code;
                            });
                            try {
                              country_state_city
                                  .getStatesOfCountry(country.code)
                                  .then((data) {
                                setState(() {
                                  states = data;
                                });
                              });
                            } catch (e) {
                              debugPrint('Country load error: $e');
                            }
                          },
                          onChange: phoneNumberChanged),
                      CustomDropdown(
                          onSelected: (val) {
                            setState(() {
                              selectedState = val;
                              selectedCity = null;
                            });
                            try {
                              country_state_city
                                  .getStateCities(selectedCountryCode!,
                                      selectedState!.isoCode)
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
                          label: 'STATE',
                          options: states
                              .map((state) => MapEntry(state.name, state))
                              .toList()),
                      CustomDropdown(
                          onSelected: (val) {
                            setState(() {
                              selectedCity = val;
                            });
                          },
                          label: 'CITY',
                          value: selectedCity,
                          options: cities
                              .map((city) => MapEntry(city.name, city))
                              .toList()),
                      MyInput(
                          label: 'STREET ADDRESS',
                          controller: addressController),
                      MyInput(
                          label: 'ADDRESS LINE 2',
                          optional: true,
                          controller: address1Controller),
                      MyInput(
                          label: 'ZIP CODE', controller: zipcodeController),
                      const SizedBox(height: 40),
                      SizedBox(
                          width: double.infinity,
                          child: MyButton(onPressed: onContinue))
                    ]),
                  ),
                )));
  }
}
