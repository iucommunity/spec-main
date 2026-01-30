import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:intl_phone_field/country_picker_dialog.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/phone_number.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class CustomPhoneField extends StatefulWidget {
  final String label;
  final String initialCode;
  final String initialNumber;
  final Function(PhoneNumber, bool) onChange;
  final Function(Country)? onCountryChanged;
  final bool optional;

  const CustomPhoneField({
    super.key,
    required this.label,
    required this.onChange,
    this.onCountryChanged,
    this.initialCode = "US",
    this.initialNumber = "",
    this.optional = false,
  });

  @override
  State<CustomPhoneField> createState() => _CustomPhoneFieldState();
}

class _CustomPhoneFieldState extends State<CustomPhoneField> {
  late String code;
  late String number;

  @override
  void initState() {
    super.initState();
    code = widget.initialCode;
    number = widget.initialNumber;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label.isNotEmpty)
          Wrap(
            children: [
              Text(
                widget.label,
                style: TextStyles.label.copyWith(color: ColorConstants.typo),
              ),
              if (widget.optional)
                Text(
                  " (OPTIONAL)",
                  style: TextStyles.label.copyWith(color: ColorConstants.typo),
                )
            ],
          ),
        const SizedBox(height: 8),
        ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Material(
              color: Colors.white,
              child: IntlPhoneField(
                initialCountryCode: widget.initialCode,
                initialValue: widget.initialNumber,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: TextStyles.field.copyWith(color: ColorConstants.typo),
                dropdownTextStyle:
                    TextStyles.field.copyWith(color: ColorConstants.typo),
                pickerDialogStyle: PickerDialogStyle(
                  // backgroundColor: ColorConstants.white,
                  countryCodeStyle:
                      TextStyles.field.copyWith(color: ColorConstants.typo),
                  countryNameStyle:
                      TextStyles.field.copyWith(color: ColorConstants.typo),
                ),
                decoration: InputDecoration(
                  counterText: "",
                  // fillColor: ColorConstants.white,
                  hintStyle:
                      TextStyles.field.copyWith(color: ColorConstants.hint),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: ColorConstants.inputBorder, width: 1.5),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: ColorConstants.inputBorder, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                textAlignVertical: TextAlignVertical.center,
                onChanged: (phone) {
                  bool isValid;
                  try {
                    isValid = phone.isValidNumber();
                  } catch (_) {
                    isValid = false;
                  }
                  widget.onChange(phone, isValid);
                  setState(() {
                    code = phone.countryISOCode;
                    number = phone.number;
                  });
                },
                onCountryChanged: (country) {
                  widget.onCountryChanged?.call(country);
                  final fullNumber = PhoneNumber.fromCompleteNumber(
                      completeNumber: country.dialCode + number);
                  final isValid = number.length >= country.minLength &&
                      number.length <= country.maxLength;
                  widget.onChange(fullNumber, isValid);
                },
              ),
            )),
      ],
    );
  }
}
