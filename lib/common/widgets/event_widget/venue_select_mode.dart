import 'package:spectraven/common/components/action_button.dart';

import 'package:flutter/material.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class VenueModeSelectionDialog extends StatelessWidget {
  const VenueModeSelectionDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(alignment: Alignment.centerRight, children: [
            SizedBox(
                width: double.infinity,
                child: Text("Set venue",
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
          SizedBox(
              width: double.infinity,
              child: ActionButton(
                  buttonText: "Custom Venue",
                  onPressed: () {
                    Navigator.pop(context, "custom");
                  })),
          const SizedBox(height: 12),
          SizedBox(
              width: double.infinity,
              child: ActionButton(
                  buttonText: "Marketplace Venue",
                  isActive: false,
                  onPressed: () {
                    Navigator.pop(context, "marketplace");
                  }))
        ]);
  }
}
