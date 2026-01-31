import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';

import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:flutter/material.dart';

class FullImageEventWidget extends StatelessWidget {
  const FullImageEventWidget({super.key, required this.event});
  final EventModel event;
  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
            width: MediaQuery.of(context).size.width - 48,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                image: DecorationImage(
                  image: CachedNetworkImageProvider(
                    event.imageUrls[0],
                  ),
                  fit: BoxFit.cover,
                )),
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Stack(children: [
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 4, horizontal: 4),
                        decoration: BoxDecoration(
                          color: const Color(0x8C232323).withValues(alpha: 0.5),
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
                                  color: Colors
                                      .white, // This color is required but will be overridden by the shader
                                  fontSize: 20,
                                  height: 1,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            )
                          ],
                        )),
                  ),
                  Positioned(
                      left: 0,
                      bottom: 0,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            Text(
                              event.name.length > 25
                                  ? '${event.name.substring(0, 25)}...'
                                  : event.name,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold),
                            ),
                            Row(
                                spacing: 6,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    IconlyLight.calendar,
                                    size: 16,
                                    color: ColorConstants.hint,
                                  ),
                                  Text(
                                      formatDateTimeRange(
                                          event.start, event.end),
                                      style: TextStyles.labelSmall
                                          .copyWith(color: ColorConstants.hint))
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
                                  Text(
                                    event.venueTitle ?? 'Not Set',
                                    style: TextStyles.labelSmall
                                        .copyWith(color: ColorConstants.hint),
                                  )
                                ])
                          ]))
                ]))));
  }
}
