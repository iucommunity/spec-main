import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';

import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:flutter/material.dart';

class DiscoverEventItem extends StatelessWidget {
  final EventModel event;
  const DiscoverEventItem({super.key, required this.event});
  String getFormattedDate(DateTime datetime) {
    return DateFormat('E, d MMM yyyy').format(datetime);
  }

  String getFormattedTimeRange(DateTime start, DateTime end) {
    return '${DateFormat('HH:mm').format(start)} - ${DateFormat('HH:mm').format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
        margin: EdgeInsets.zero,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 3,
        child: Padding(
          padding: EdgeInsetsGeometry.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: double.infinity,
                      child: CachedNetworkImage(
                        imageUrl:
                            event.imageUrls.isEmpty ? '' : event.imageUrls[0],
                        height: 250,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) =>
                            const Icon(Icons.error),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 4, horizontal: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Column(
                          children: [
                            Text(
                              event.start.day.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                height: 1,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            ShaderMask(
                              shaderCallback: (bounds) =>
                                  ColorConstants.gradient.createShader(bounds),
                              child: Text(
                                DateFormat('MMM')
                                    .format(event.start)
                                    .toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  height: 1,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            )
                          ],
                        )),
                  )
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(event.name, style: TextStyles.h3),
                    const SizedBox(height: 4),

                    // DateTime line
                    Row(
                      children: [
                        Icon(
                          IconlyLight.calendar,
                          size: 16,
                          color: ColorConstants.hint,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            formatDateTimeRange(event.start, event.end),
                            style: TextStyles.labelSmall
                                .copyWith(color: ColorConstants.hint),
                          ),
                        ),
                      ],
                    ),
                    // Venue line
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          IconlyLight.location,
                          size: 16,
                          color: ColorConstants.hint,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(
                                event.venueTitle ?? 'Not Set',
                                style: TextStyles.labelSmall
                                    .copyWith(color: ColorConstants.hint),
                              ),
                              if (event.fullAddress != null)
                                Text(
                                  event.fullAddress!,
                                  style: TextStyles.labelSmall
                                      .copyWith(color: ColorConstants.hint),
                                )
                            ]))
                      ],
                    ),
                    Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                            onTap: () {
                              // context.push('/');
                              // Navigator.pushNamed(
                              //     context, MyRoutes.attachedVideos,
                              //     arguments: {'event_id': event.id});
                            },
                            child: Text(
                              "See Attached Videos",
                              style: TextStyles.s13w400.copyWith(
                                decoration: TextDecoration.underline,
                                decorationColor: ColorConstants.primaryBlue,
                                color: ColorConstants.primaryBlue,
                              ),
                            )))
                  ],
                ),
              ),
            ],
          ),
        ));
  }
}
