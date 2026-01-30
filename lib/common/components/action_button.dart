import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:flutter/material.dart';

class ActionButton extends StatelessWidget {
  final String buttonText;
  final void Function()? onPressed;
  final bool isActive;
  final IconData? icon;

  const ActionButton({
    super.key,
    required this.buttonText,
    this.onPressed,
    this.isActive = true,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: ColorConstants.primaryBlue),
        ),
        backgroundColor:
            isActive ? ColorConstants.primaryBlue : Colors.transparent,
        shadowColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 18,
              color: isActive ? Colors.white : ColorConstants.primaryBlue,
            ),
            const SizedBox(width: 8),
          ],
          Text(
            buttonText,
            style: TextStyles.buttonSmall.copyWith(
              color: isActive ? Colors.white : ColorConstants.primaryBlue,
            ),
          ),
        ],
      ),
    );
  }
}
