import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:omni_datetime_picker/omni_datetime_picker.dart';
import 'package:spectraven/design/tokens.dart';

class DateTimeRangeSelector extends StatefulWidget {
  final String label;
  final String placeholder;
  final bool optional;
  final Function(DateTime start, DateTime end)? onChange;
  const DateTimeRangeSelector(
      {super.key,
      this.label = "",
      this.placeholder = "",
      this.onChange,
      this.optional = false});

  @override
  _DateTimeRangeSelectorState createState() => _DateTimeRangeSelectorState();
}

String formatDateTimeRange(DateTime start, DateTime end) {
  final dateFormat = DateFormat('MMM d, yyyy'); // Jan 5, 2025
  final dateTimeFormat =
      DateFormat('MMM d, yyyy h:mm a'); // Jan 5, 2025 10:00 AM
  final timeFormat = DateFormat('h:mm a'); // 10:00 AM
  final monthDayFormat = DateFormat('MMM d'); // Jan 5
  final dayFormat = DateFormat('d'); // 5

  if (start.year == end.year &&
      start.month == end.month &&
      start.day == end.day) {
    // Same day → "Jan 5, 2025 10:00 AM – 11:30 AM"
    return '${dateFormat.format(start)} ${timeFormat.format(start)} – ${timeFormat.format(end)}';
  } else if (start.year == end.year && start.month == end.month) {
    // Same month → "Jan 5, 10:00 AM – 7, 11:30 AM, 2025"
    return '${monthDayFormat.format(start)} ${timeFormat.format(start)} – '
        '${dayFormat.format(end)}, ${timeFormat.format(end)}, ${start.year}';
  } else if (start.year == end.year) {
    // Same year → "Jan 30, 10:00 AM – Feb 2, 11:30 AM, 2025"
    return '${monthDayFormat.format(start)} ${timeFormat.format(start)} – '
        '${monthDayFormat.format(end)} ${timeFormat.format(end)}, ${start.year}';
  } else {
    // Different years → "Dec 30, 2024 10:00 AM – Jan 2, 2025 11:30 AM"
    return '${dateTimeFormat.format(start)} – ${dateTimeFormat.format(end)}';
  }
}

class _DateTimeRangeSelectorState extends State<DateTimeRangeSelector> {
  TextEditingController controller = TextEditingController();
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        if (widget.label.isNotEmpty)
          Wrap(children: [
            Text(widget.label,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary)),
            if (widget.optional)
              const Text(" (OPTIONAL)",
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary)),
          ]),
        CupertinoTextField(
          controller: controller,
          onTap: () async {
            // Step 1: Pick start date/time
            final start = await showOmniDateTimePicker(
              context: context,
              title: const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Select Start Date & Time',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              firstDate: DateTime.now(),
              initialDate: DateTime.now(),
            );
            if (start == null || !context.mounted) return;

            // Step 2: Pick end date/time (only dates >= start are selectable)
            DateTime endInitial = start.add(const Duration(minutes: 15));
            var end = await showOmniDateTimePicker(
              context: context,
              title: const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Select End Date & Time',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              firstDate: start,
              initialDate: endInitial,
            );
            if (end == null || !context.mounted) return;

            // If same day and end time <= start time, bump to start + 15 min
            if (end.year == start.year &&
                end.month == start.month &&
                end.day == start.day &&
                !end.isAfter(start)) {
              end = start.add(const Duration(minutes: 15));
            }

            widget.onChange!(start, end);
            controller.text = formatDateTimeRange(start, end);
          },
          style: const TextStyle(
              fontSize: 14, color: AppColors.textPrimary, height: 1.5),
          placeholder: widget.placeholder,
          readOnly: true,
          placeholderStyle: const TextStyle(
              fontSize: 14, color: AppColors.textMuted, height: 1.5),
          prefix: const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(
                CupertinoIcons.calendar,
                color: AppColors.textMuted,
              )),
          suffix: const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(
                Icons.keyboard_arrow_down,
                color: AppColors.textMuted,
              )),
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 12,
          ),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: Border.all(color: AppColors.glassBorder)),
        )
      ],
    );
  }
}
