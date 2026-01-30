
import 'package:flutter/material.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class GradientButton extends StatelessWidget {
  final String buttonText;
  final void Function()? onPressed;
  final bool isDoingAction;
  const GradientButton(
      {super.key,
      this.onPressed,
      this.buttonText = "Continue",
      this.isDoingAction = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: null,
        borderRadius: BorderRadius.circular(175758),
        gradient: ColorConstants.gradient,
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
        ),
        onPressed: isDoingAction ? () {} : (onPressed ?? () {}),
        child: Text(
          buttonText,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
    );
  }
}
