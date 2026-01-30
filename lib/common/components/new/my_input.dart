import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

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
      spacing: 8,
      children: [
        if (widget.label.isNotEmpty)
          Wrap(children: [
            Text(widget.label, style: TextStyles.label),
            if (widget.optional) Text(" (OPTIONAL)", style: TextStyles.label)
          ]),
        CupertinoTextField(
          controller: widget.controller,
          onChanged: widget.onChange,
          obscureText: widget.obscureText,
          keyboardType: widget.keyboardType,
          inputFormatters: widget.inputFormatters,
          autofocus: widget.autofocus,
          maxLines: widget.multiline ? widget.maxLines : 1,
          minLines: widget.multiline ? widget.minLines : null,
          style: TextStyles.field,
          placeholder: widget.multiline ? null : widget.placeholder,
          placeholderStyle: TextStyles.field.copyWith(
            color: ColorConstants.hint,
          ),
          prefix: Padding(
              padding: EdgeInsets.only(left: 8), child: widget.prefixIcon),
          suffix: Padding(
              padding: EdgeInsets.only(right: 8), child: widget.suffixIcon),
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
