import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';
import 'dropdownbutton2.dart';

class CustomDropdown extends StatefulWidget {
  final void Function(dynamic) onSelected;
  final String placeholder;
  final String label;
  final List<MapEntry<String, dynamic>> options;
  final dynamic value;
  final bool optional;

  const CustomDropdown({
    super.key,
    required this.onSelected,
    required this.options,
    this.placeholder = '',
    this.label = '',
    this.value,
    this.optional = false,
  });

  @override
  State<CustomDropdown> createState() => CustomDropdownState();
}

class CustomDropdownState extends State<CustomDropdown> {
  @override
  Widget build(BuildContext context) {
    final displayValue = widget.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label.isNotEmpty)
          Wrap(
            children: [
              Text(widget.label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: AppColors.textSecondary,
                  )),
              if (widget.optional)
                const Text(
                  " (OPTIONAL)",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
        const SizedBox(height: 8),
        Material(
            color: Colors.transparent,
            child: DropdownButtonHideUnderline(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.sm),
                child: DropdownButton2(
                  isExpanded: true,
                  buttonWidth: double.infinity,
                  buttonPadding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                  icon: const Icon(Icons.keyboard_arrow_down,
                      color: AppColors.icon),
                  buttonDecoration: BoxDecoration(
                    color: AppColors.glassFill,
                    border: Border.all(
                        color: AppColors.glassBorder, width: 1.5),
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                  dropdownDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadii.xs),
                      color: AppColors.surface,
                      border: Border.all(color: AppColors.glassBorder)),
                  hint: Text(
                    widget.placeholder,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.textMuted,
                    ),
                  ),
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                  value: displayValue,
                  dropdownMaxHeight: 200,
                  onChanged: widget.onSelected,
                  items: widget.options
                      .map((item) => DropdownMenuItem<dynamic>(
                            value: item.value,
                            child: Text(
                              item.key,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ))
                      .toList(),
                ),
              ),
            )),
      ],
    );
  }
}
