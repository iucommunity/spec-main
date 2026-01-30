import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/event_model.dart';

class MyEventsEventItem extends StatelessWidget {
  final EventModel event;
  const MyEventsEventItem({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
        margin: EdgeInsets.zero,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 3,
        child: Padding(
          padding: EdgeInsetsGeometry.all(16),
          child: Row(
              spacing: 18,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CachedNetworkImage(
                      imageUrl: event.imageUrls[0],
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) =>
                          const Icon(Icons.error_outline),
                    )),
                Expanded(
                    child: Column(
                        spacing: 4,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(event.name, style: TextStyles.h3),
                      const SizedBox(height: 4),
                      Row(
                          spacing: 6,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              IconlyLight.calendar,
                              size: 16,
                              color: ColorConstants.hint,
                            ),
                            Expanded(
                                child: Text(
                                    formatDateTimeRange(event.start, event.end),
                                    style: TextStyles.labelSmall
                                        .copyWith(color: ColorConstants.hint)))
                          ]),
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
                    ]))
              ]),
        ));
  }
}
