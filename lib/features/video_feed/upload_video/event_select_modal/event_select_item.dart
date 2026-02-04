import 'package:easy_localization/easy_localization.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:flutter/material.dart';

class EventSelectItem extends StatelessWidget {
  final EventModel event;
  final bool selected;
  const EventSelectItem(
      {super.key, required this.event, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      color: ColorConstants.backgroundColor,
      surfaceTintColor: selected ? ColorConstants.primaryPurple : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 5,
      child: Padding(
          padding: EdgeInsetsGeometry.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(event.name,
                  style: TextStyles.h3
                      .copyWith(color: ColorConstants.primaryBlue)),
              const SizedBox(
                height: 16,
              ),
              Row(spacing: 6, children: [
                Icon(
                  IconlyLight.calendar,
                  size: 16,
                  color: ColorConstants.hint,
                ),
                Expanded(
                    child: Text(formatDateTimeRange(event.start, event.end),
                        style: TextStyles.labelSmall
                            .copyWith(color: ColorConstants.hint))),
              ]),
              const SizedBox(
                height: 4,
              ),
              Row(
                  spacing: 6,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      IconlyLight.location,
                      size: 16,
                      color: ColorConstants.hint,
                    ),
                    Expanded(
                        child: Text(
                      event.venueTitle ?? 'Not Set',
                      style: TextStyles.labelSmall
                          .copyWith(color: ColorConstants.hint),
                    ))
                  ])
            ],
          )),
    );
  }
}
