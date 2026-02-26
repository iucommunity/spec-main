import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:omni_datetime_picker/omni_datetime_picker.dart';
import 'package:spectraven/design/tokens.dart';

class DateTimeRangeSelector extends StatefulWidget {
  final String label;
  final bool optional;
  final Function(DateTime start, DateTime end)? onChange;
  const DateTimeRangeSelector(
      {super.key,
      this.label = "",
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
  final TextEditingController _startController = TextEditingController();
  final TextEditingController _endController = TextEditingController();
  DateTime? _start;
  DateTime? _end;

  static final DateFormat _displayFormat = DateFormat('MMM d, yyyy h:mm a');

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final minTime = now.add(const Duration(minutes: 5));

    final picked = await showOmniDateTimePicker(
      context: context,
      initialDate: _start ?? minTime,
      firstDate: now,
    );
    if (picked == null || !mounted) return;

    // Enforce: if today, time must be at least now + 5 min
    var start = picked;
    if (_isSameDay(start, now) && start.isBefore(minTime)) {
      start = minTime;
    }

    setState(() {
      _start = start;
      _startController.text = _displayFormat.format(start);
    });

    // If end is before start + 15 min, reset it
    if (_end != null && _end!.isBefore(start.add(const Duration(minutes: 15)))) {
      final newEnd = start.add(const Duration(minutes: 15));
      setState(() {
        _end = newEnd;
        _endController.text = _displayFormat.format(newEnd);
      });
    }

    _notifyChange();
  }

  Future<void> _pickEnd() async {
    final now = DateTime.now();
    final minEnd = _start != null
        ? _start!.add(const Duration(minutes: 15))
        : now.add(const Duration(minutes: 20));

    final picked = await showOmniDateTimePicker(
      context: context,
      initialDate: _end ?? minEnd,
      firstDate: _start ?? now,
    );
    if (picked == null || !mounted) return;

    // Enforce: end must be at least start + 15 min
    var end = picked;
    if (end.isBefore(minEnd)) {
      end = minEnd;
    }

    setState(() {
      _end = end;
      _endController.text = _displayFormat.format(end);
    });

    _notifyChange();
  }

  void _notifyChange() {
    if (_start != null && _end != null && widget.onChange != null) {
      widget.onChange!(_start!, _end!);
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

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
        // Start date/time picker
        _buildPickerField(
          controller: _startController,
          placeholder: 'Start Date & Time',
          onTap: _pickStart,
        ),
        // End date/time picker
        _buildPickerField(
          controller: _endController,
          placeholder: 'End Date & Time',
          onTap: _pickEnd,
        ),
      ],
    );
  }

  Widget _buildPickerField({
    required TextEditingController controller,
    required String placeholder,
    required VoidCallback onTap,
  }) {
    return CupertinoTextField(
      controller: controller,
      onTap: onTap,
      style: const TextStyle(
          fontSize: 14, color: AppColors.textPrimary, height: 1.5),
      placeholder: placeholder,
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
    );
  }
}
