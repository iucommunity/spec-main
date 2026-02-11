import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/glass_card.dart';
import 'package:flutter/material.dart';

class EventSelectItem extends StatelessWidget {
  final EventModel event;
  final bool selected;
  const EventSelectItem(
      {super.key, required this.event, required this.selected});

  @override
  Widget build(BuildContext context) {
    return GlassCardLite(
      borderRadius: AppRadii.md,
      padding: const EdgeInsets.all(16),
      shadows: selected ? AppEffects.glowShadow : null,
      child: Container(
        decoration: selected
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.primary, width: 1.5),
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(event.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      )),
                ),
                if (selected)
                  const Icon(Icons.check_circle_rounded,
                      color: AppColors.primary, size: 20),
              ],
            ),
            const SizedBox(height: 12),
            Row(spacing: 6, children: [
              const Icon(
                IconlyLight.calendar,
                size: 15,
                color: AppColors.textMuted,
              ),
              Expanded(
                  child: Text(formatDateTimeRange(event.start, event.end),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ))),
            ]),
            const SizedBox(height: 4),
            Row(
                spacing: 6,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    IconlyLight.location,
                    size: 15,
                    color: AppColors.textMuted,
                  ),
                  Expanded(
                      child: Text(
                    event.venueTitle ?? 'Not Set',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ))
                ])
          ],
        ),
      ),
    );
  }
}
