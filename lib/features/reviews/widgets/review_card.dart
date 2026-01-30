import 'package:easy_localization/easy_localization.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/models/review_model.dart';
import 'package:flutter/material.dart';

class ReviewCard extends StatelessWidget {
  final ReviewModel review;
  final EventModel event;
  final bool showEventName;

  const ReviewCard(
      {super.key,
      required this.review,
      required this.event,
      this.showEventName = true});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x8c232323),
        borderRadius: BorderRadius.circular(24.0),
      ),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showEventName)
            Text(
              event.name,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.0,
                  fontWeight: FontWeight.bold),
            ),
          if (showEventName) const SizedBox(height: 4.0),
          Row(
            children: [
              for (var i = 0; i < 5; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 2.0),
                  child: Image.asset(
                    i < review.rating
                        ? 'assets/icons/filled_star.png'
                        : 'assets/icons/star.png',
                    width: 12,
                    height: 12,
                  ),
                ),
              const SizedBox(
                width: 8.0,
              ),
              Text(
                DateFormat('d MMMM yyyy').format(review.createdAt.toDate()),
                style: const TextStyle(color: Colors.grey, fontSize: 14.0),
              ),
            ],
          ),
          const SizedBox(
            height: 8.0,
          ),
          Text(
            review.content,
            style: const TextStyle(color: Colors.white, fontSize: 14.0),
          ),
          const SizedBox(
            height: 16.0,
          ),
          Row(
            children: [
              Container(
                width: 72,
                height: 54.0,
                decoration: BoxDecoration(
                  color: const Color(0xff494949),
                  borderRadius: BorderRadius.circular(12.0),
                ),
                margin: const EdgeInsets.only(right: 8.0),
              ),
              Container(
                width: 72,
                height: 54.0,
                decoration: BoxDecoration(
                  color: const Color(0xff494949),
                  borderRadius: BorderRadius.circular(12.0),
                ),
                margin: const EdgeInsets.only(right: 8.0),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
