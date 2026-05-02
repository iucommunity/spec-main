import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

/// Tap-to-select availability widget. Replaces the free-text availability
/// input on the vendor onboarding Catalog step and on the New/Edit Listing
/// page.
///
/// Lets the vendor pick a start/end day of the week and a start/end time
/// of the day. The selected combination is serialized to a string like:
///   "Mon-Fri 09:00 AM - 05:00 PM"
/// and emitted via [onChanged]. The widget can also parse that exact format
/// from [initialValue] so editing an existing listing keeps working.
class AvailabilitySelector extends StatefulWidget {
  /// Existing availability string (formatted like "Mon-Fri 09:00 AM - 05:00 PM").
  /// Anything else is treated as no-prior-selection.
  final String? initialValue;

  /// Called whenever any of the four selectors changes. Always emits a
  /// fully-formatted string in the canonical format above.
  final ValueChanged<String> onChanged;

  const AvailabilitySelector({
    super.key,
    this.initialValue,
    required this.onChanged,
  });

  @override
  State<AvailabilitySelector> createState() => _AvailabilitySelectorState();
}

class _AvailabilitySelectorState extends State<AvailabilitySelector> {
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  String _startDay = 'Mon';
  String _endDay = 'Fri';
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 17, minute: 0);

  @override
  void initState() {
    super.initState();
    _parseInitial(widget.initialValue);
  }

  /// Best-effort parse of the canonical "Mon-Fri 09:00 AM - 05:00 PM" form.
  /// Anything that doesn't match falls back to the defaults set in the
  /// field declarations above.
  void _parseInitial(String? raw) {
    if (raw == null || raw.trim().isEmpty) return;
    final match = RegExp(
            r'^(\w{3})-(\w{3})\s+(\d{1,2}):(\d{2})\s*(AM|PM)\s*-\s*(\d{1,2}):(\d{2})\s*(AM|PM)$')
        .firstMatch(raw.trim());
    if (match == null) return;
    final s = match.group(1)!;
    final e = match.group(2)!;
    if (_days.contains(s)) _startDay = s;
    if (_days.contains(e)) _endDay = e;
    _startTime = _parseTime(
      int.parse(match.group(3)!),
      int.parse(match.group(4)!),
      match.group(5)!,
    );
    _endTime = _parseTime(
      int.parse(match.group(6)!),
      int.parse(match.group(7)!),
      match.group(8)!,
    );
  }

  TimeOfDay _parseTime(int hour12, int minute, String ampm) {
    int hour24 = hour12 % 12;
    if (ampm == 'PM') hour24 += 12;
    return TimeOfDay(hour: hour24, minute: minute);
  }

  String _formatTime(TimeOfDay t) {
    final hour12 = t.hour == 0 ? 12 : (t.hour > 12 ? t.hour - 12 : t.hour);
    final ampm = t.hour < 12 ? 'AM' : 'PM';
    final h = hour12.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m $ampm';
  }

  String _serialize() =>
      '$_startDay-$_endDay ${_formatTime(_startTime)} - ${_formatTime(_endTime)}';

  void _emit() => widget.onChanged(_serialize());

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
    _emit();
  }

  void _pickDay(bool isStart) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
      ),
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                isStart ? 'Start day' : 'End day',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            ..._days.map(
              (d) => ListTile(
                title: Text(
                  d,
                  style: const TextStyle(color: AppColors.textPrimary),
                ),
                onTap: () => Navigator.pop(context, d),
              ),
            ),
          ],
        ),
      ),
    );
    if (selected == null) return;
    setState(() {
      if (isStart) {
        _startDay = selected;
      } else {
        _endDay = selected;
      }
    });
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Availability',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _selectorTile('From', _startDay, () => _pickDay(true))),
            const SizedBox(width: 12),
            Expanded(child: _selectorTile('To', _endDay, () => _pickDay(false))),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _selectorTile(
                'Start time',
                _formatTime(_startTime),
                () => _pickTime(true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _selectorTile(
                'End time',
                _formatTime(_endTime),
                () => _pickTime(false),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _selectorTile(String label, String value, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down,
                    color: AppColors.textMuted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
