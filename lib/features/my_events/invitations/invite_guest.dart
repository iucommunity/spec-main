import 'package:flutter/material.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/design/tokens.dart';

class GuestAddModeDialog extends StatelessWidget {
  final String eventId;
  const GuestAddModeDialog({required this.eventId, super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          alignment: Alignment.centerRight,
          children: [
            SizedBox(
              width: double.infinity,
              child: Text(
                'Invite Guest',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.close_rounded,
                size: 22,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
        ActionButton(
          buttonText: 'Enter guest details',
          icon: Icons.edit_rounded,
          onPressed: () => Navigator.pop(context, 'manual'),
        ),
        const SizedBox(height: AppSpacing.md),
        ActionButton(
          buttonText: 'Import from phone contacts',
          icon: Icons.contacts_rounded,
          isActive: false,
          onPressed: () => Navigator.pop(context, 'contact'),
        ),
      ],
    );
  }
}
