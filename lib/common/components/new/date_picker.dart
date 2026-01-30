import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class MyDatePicker extends StatefulWidget {
  final String label;
  final String placeholder;
  final bool optional;
  final Function(DateTime start)? onChange;
  const MyDatePicker(
      {super.key,
      this.label = "",
      this.placeholder = "",
      this.onChange,
      this.optional = false});

  @override
  _MyDatePickerState createState() => _MyDatePickerState();
}

String formatDateTime(DateTime start) {
  final dateFormat = DateFormat('MMM d, yyyy');
  return dateFormat.format(start);
}

class _MyDatePickerState extends State<MyDatePicker> {
  TextEditingController controller = TextEditingController();
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        if (widget.label.isNotEmpty)
          Wrap(children: [
            Text(widget.label, style: TextStyles.label),
            if (widget.optional) Text(" (OPTIONAL)", style: TextStyles.label)
          ]),
        CupertinoTextField(
          controller: controller,
          onTap: () async {
            final DateTime? picked = await showDatePicker(
              context: context,
              initialDate: DateTime.now(),
              firstDate: DateTime.now(),
              lastDate: DateTime(9999),
              builder: (context, child) => Theme(
                data: ThemeData.light().copyWith(
                  colorScheme: const ColorScheme.light(
                    primary: ColorConstants.primaryBlue,
                  ),
                ),
                child: child as Widget,
              ),
            );
            if (picked != null) {
              widget.onChange!(picked);
              controller.text = formatDateTime(picked);
            }
          },
          style: TextStyles.field,
          placeholder: widget.placeholder,
          readOnly: true,
          placeholderStyle:
              TextStyles.field.copyWith(color: ColorConstants.hint),
          prefix: Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(
                CupertinoIcons.calendar,
                color: ColorConstants.icon,
              )),
          suffix: Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(
                Icons.keyboard_arrow_down,
                color: ColorConstants.icon,
              )),
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 12,
          ),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: ColorConstants.inputBorder, width: 1.5)),
        )
      ],
    );
  }
}
