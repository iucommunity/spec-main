import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/event_model.dart';

class EventUIItem extends StatelessWidget {
  final EventModel event;
  const EventUIItem({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    const double cardWidth = 250;

    return GestureDetector(
      onTap: () => context.push('/explore_events/${event.id}'),
      child: SizedBox(
        width: cardWidth,
        child: Card(
          margin: EdgeInsets.zero,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 3,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min, // height adapts to content
              children: [
                // Image + date badge
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                        imageUrl: event.imageUrls.isEmpty ? '' : event.imageUrls[0],
                        width: double.infinity,
                        height: 150,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) =>
                            const Icon(Icons.error),
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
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
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                height: 1,
                              ),
                            ),
                            ShaderMask(
                              shaderCallback: (bounds) =>
                                  ColorConstants.gradient.createShader(bounds),
                              child: Text(
                                DateFormat('MMM').format(event.start).toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white, // overridden by shader
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  height: 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Event title
                Text(
                  event.name,
                  style: TextStyles.h3,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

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
                        style: TextStyles.labelSmall.copyWith(color: ColorConstants.hint),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 4),

                // Venue line
                Row(
                  children: [
                    Icon(
                      IconlyLight.location,
                      size: 16,
                      color: ColorConstants.hint,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        event.venueTitle ?? 'Not Set',
                        style: TextStyles.labelSmall.copyWith(color: ColorConstants.hint),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
