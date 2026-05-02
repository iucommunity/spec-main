import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:spectraven/design/tokens.dart';

/// Numeric-only input field for prices/capacity.
///
/// Two layers of protection:
/// 1. `inputFormatters` block disallowed characters at the keystroke level
///    so a `$`, letter or other symbol never even enters the field.
/// 2. If the controller already contains an invalid character (e.g. from
///    paste), the border turns red and a short hint appears beneath.
///
/// Used everywhere the vendor enters a price or capacity so the warning
/// behaviour is consistent across registration and the New/Edit Listing page.
class PriceInputField extends StatefulWidget {
  final TextEditingController controller;
  final String placeholder;

  /// When true, decimal point is allowed (prices). When false, integer-only
  /// (capacity).
  final bool allowDecimal;

  const PriceInputField({
    super.key,
    required this.controller,
    required this.placeholder,
    this.allowDecimal = true,
  });

  @override
  State<PriceInputField> createState() => _PriceInputFieldState();
}

class _PriceInputFieldState extends State<PriceInputField> {
  bool _hasInvalidChars = false;

  RegExp get _pattern => widget.allowDecimal
      ? RegExp(r'^\d*\.?\d*$')
      : RegExp(r'^\d*$');

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_check);
    _check();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_check);
    super.dispose();
  }

  void _check() {
    final text = widget.controller.text;
    final invalid = text.isNotEmpty && !_pattern.hasMatch(text);
    if (invalid != _hasInvalidChars && mounted) {
      setState(() => _hasInvalidChars = invalid);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CupertinoTextField(
          controller: widget.controller,
          placeholder: widget.placeholder,
          keyboardType: TextInputType.numberWithOptions(
              decimal: widget.allowDecimal),
          inputFormatters: [
            FilteringTextInputFormatter.allow(_pattern),
          ],
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textPrimary,
            height: 1.5,
          ),
          placeholderStyle: const TextStyle(
            fontSize: 14,
            color: AppColors.textMuted,
            height: 1.5,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            border: Border.all(
              // Red outline warns the user when invalid characters slip in
              // (e.g. via paste).
              color:
                  _hasInvalidChars ? AppColors.error : AppColors.glassBorder,
              width: _hasInvalidChars ? 1.5 : 1,
            ),
          ),
        ),
        if (_hasInvalidChars) ...[
          const SizedBox(height: 4),
          Text(
            widget.allowDecimal
                ? 'Numbers and a single decimal point only.'
                : 'Numbers only.',
            style: const TextStyle(fontSize: 12, color: AppColors.error),
          ),
        ],
      ],
    );
  }
}
