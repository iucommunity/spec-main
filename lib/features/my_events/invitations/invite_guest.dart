import 'package:spectraven/common/components/action_button.dart';

import 'package:flutter/material.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class GuestAddModeDialog extends StatelessWidget {
  final String eventId;
  const GuestAddModeDialog({required this.eventId, super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(alignment: Alignment.centerRight, children: [
            SizedBox(
                width: double.infinity,
                child: Text("Invite Guest",
                    textAlign: TextAlign.center, style: TextStyles.h3)),
            IconButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(
                  Icons.close,
                  size: 24,
                  color: Color(0xFF9BA2A6),
                ))
          ]),
          const SizedBox(height: 24),
          ActionButton(
              buttonText: "Enter guest details",
              onPressed: () {
                Navigator.pop(context, "manual");
              }),
          const SizedBox(height: 12),
          ActionButton(
              buttonText: "Import from phone contacts",
              isActive: false,
              onPressed: () {
                Navigator.pop(context, "contact");
              })
        ]);
  }
}
