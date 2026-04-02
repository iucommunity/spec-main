import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:intl_phone_field/country_picker_dialog.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/phone_number.dart';
import 'package:spectraven/design/tokens.dart';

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
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: AppColors.textSecondary,
                ),
              ),
              if (widget.optional)
                const Text(
                  " (OPTIONAL)",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: AppColors.textMuted,
                  ),
                )
            ],
          ),
        const SizedBox(height: 8),
        ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            child: Material(
              color: Colors.transparent,
              child: IntlPhoneField(
                initialCountryCode: widget.initialCode,
                initialValue: widget.initialNumber,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textPrimary,
                ),
                dropdownTextStyle: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textPrimary,
                ),
                dropdownIcon: const Icon(
                  Icons.arrow_drop_down,
                  color: AppColors.icon,
                ),
                pickerDialogStyle: PickerDialogStyle(
                  backgroundColor: AppColors.surface,
                  countryCodeStyle: const TextStyle(
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                  countryNameStyle: const TextStyle(
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                  searchFieldInputDecoration: InputDecoration(
                    hintText: 'Search country...',
                    hintStyle: const TextStyle(color: AppColors.textMuted),
                    filled: true,
                    fillColor: AppColors.glassFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                decoration: InputDecoration(
                  counterText: "",
                  filled: true,
                  fillColor: AppColors.glassFill,
                  hintStyle: const TextStyle(
                    fontSize: 16,
                    color: AppColors.textMuted,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    borderSide: const BorderSide(
                        color: AppColors.glassBorder, width: 1.5),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    borderSide: const BorderSide(
                        color: AppColors.glassBorder, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    borderSide: const BorderSide(
                        color: AppColors.primary, width: 1.5),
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
