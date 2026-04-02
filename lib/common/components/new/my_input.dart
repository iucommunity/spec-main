import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:spectraven/design/tokens.dart';

class MyInput extends StatefulWidget {
  final String label;
  final String placeholder;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final bool optional;
  final bool autofocus;
  final bool multiline;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final int? minLines;
  final int? maxLines;
  final Function(String)? onChange;
  const MyInput(
      {super.key,
      this.label = "",
      this.placeholder = "",
      this.controller,
      this.prefixIcon,
      this.suffixIcon,
      this.onChange,
      this.minLines = 1,
      this.maxLines = 8,
      this.multiline = false,
      this.keyboardType = TextInputType.text,
      this.inputFormatters = const [],
      this.obscureText = false,
      this.optional = false,
      this.autofocus = false});

  @override
  _MyInputState createState() => _MyInputState();
}

class _MyInputState extends State<MyInput> {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label.isNotEmpty) ...[
          Wrap(children: [
            Text(widget.label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                )),
            if (widget.optional)
              const Text(" (OPTIONAL)",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  )),
          ]),
          const SizedBox(height: 8),
        ],
        CupertinoTextField(
          controller: widget.controller,
          onChanged: widget.onChange,
          obscureText: widget.obscureText,
          keyboardType: widget.keyboardType,
          inputFormatters: widget.inputFormatters,
          autofocus: widget.autofocus,
          maxLines: widget.multiline ? widget.maxLines : 1,
          minLines: widget.multiline ? widget.minLines : null,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w400,
            color: AppColors.textPrimary,
            height: 1.5,
          ),
          placeholder: widget.multiline ? null : widget.placeholder,
          placeholderStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w400,
            color: AppColors.textMuted,
            height: 1.5,
          ),
          cursorColor: AppColors.primary,
          prefix: Padding(
              padding: const EdgeInsets.only(left: 12), child: widget.prefixIcon),
          suffix: Padding(
              padding: const EdgeInsets.only(right: 12), child: widget.suffixIcon),
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: AppColors.glassFill,
            borderRadius: BorderRadius.circular(AppRadii.sm),
            border: Border.all(color: AppColors.glassBorder, width: 1),
          ),
        )
      ],
    );
  }
}
