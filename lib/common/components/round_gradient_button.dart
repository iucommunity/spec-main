import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

class RoundGradientButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String text;

  const RoundGradientButton(
      {Key? key, required this.onPressed, required this.text})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 96,
        height: 44,
        decoration: BoxDecoration(
          gradient: AppGradients.primary,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          boxShadow: AppEffects.glowShadow,
        ),
        child: Center(
          child: Text(
            text,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
