import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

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
          borderRadius: BorderRadius.circular(AppRadii.sm),
          side: const BorderSide(color: AppColors.primary),
        ),
        backgroundColor:
            isActive ? AppColors.primary : Colors.transparent,
        shadowColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 18,
              color: isActive ? Colors.white : AppColors.primary,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              buttonText,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : AppColors.primary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
