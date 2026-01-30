import 'package:flutter/material.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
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
                  style: TextStyles.label.copyWith(color: ColorConstants.typo)),
              if (widget.optional)
                Text(
                  " (OPTIONAL)",
                  style: TextStyles.label.copyWith(color: ColorConstants.typo),
                ),
            ],
          ),
        const SizedBox(height: 8),
        Material(
            color: Colors.transparent,
            child: DropdownButtonHideUnderline(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: DropdownButton2(
                  isExpanded: true,
                  buttonWidth: double.infinity,
                  buttonPadding: EdgeInsets.fromLTRB(16, 0, 8, 0),
                  icon: const Icon(Icons.keyboard_arrow_down,
                      color: ColorConstants.icon),
                  buttonDecoration: BoxDecoration(
                    color: Colors.transparent,
                    border: Border.all(
                        color: ColorConstants.inputBorder, width: 1.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  dropdownDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.white),
                  hint: Text(
                    widget.placeholder,
                    style:
                        TextStyles.field.copyWith(color: ColorConstants.hint),
                  ),
                  style: TextStyles.field.copyWith(color: ColorConstants.typo),
                  value: displayValue,
                  dropdownMaxHeight: 200,
                  onChanged: widget.onSelected,
                  items: widget.options
                      .map((item) => DropdownMenuItem<dynamic>(
                            value: item.value,
                            child: Text(
                              item.key,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyles.field.copyWith(
                                color: ColorConstants.typo,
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
