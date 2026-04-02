import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/models/review_model.dart';
import 'package:spectraven/features/reviews/widgets/review_card.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';

class ReviewForMe extends StatefulWidget {
  const ReviewForMe({super.key});

  @override
  ReviewForMeState createState() => ReviewForMeState();
}

class ReviewForMeState extends State<ReviewForMe>
    with AutomaticKeepAliveClientMixin {
  final PageController _pageController = PageController();
  EventModel? _selectedEvent;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Expanded(
          child: PageView(
            controller: _pageController,
            children: [
              // First page: Events
              EventsPage(
                onEventSelected: (event) {
                  setState(() {
                    _selectedEvent = event;
                  });
                  _pageController.nextPage(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeInOut,
                  );
                },
              ),
              // Second page: Reviews
              _selectedEvent == null
                  ? Container()
                  : ReviewsPage(
                      event: _selectedEvent!,
                      goBack: () {
                        _pageController.previousPage(
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeInOut);
                      })
            ],
          ),
        ),
      ],
    );
  }

  @override
  bool get wantKeepAlive => true;
}

class EventsPage extends StatefulWidget {
  final Function(EventModel) onEventSelected;

  const EventsPage({required this.onEventSelected, super.key});

  @override
  _EventsPageState createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  final _anim = ListAnimationTracker();
  final query = FirebaseFirestore.instance
      .collection('events')
      .where(Filter.and(Filter('user_id', isEqualTo: AuthService.me!.uid),
          Filter('status', isEqualTo: 'finished')))
      .orderBy('start', descending: true);

  @override
  Widget build(BuildContext context) {
    return FirestoreListView.separated(
        query: query,
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        loadingBuilder: (context) => const LoadingOverlay(),
        errorBuilder: (context, obj, trace) => const NoDataWidget(),
        emptyBuilder: (context) => const NoDataWidget(text: 'No Events'),
        itemBuilder: (context, snapshot) {
          final event = EventModel.fromMap(snapshot.data(), snapshot.id);
          return _anim.wrap(GestureDetector(
              onTap: () {
                widget.onEventSelected(event);
              },
              child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: const Color(0x8c232323),
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(event.name,
                            style: TextStyles.h5
                                .copyWith(color: ColorConstants.primaryBlue)),
                        const SizedBox(height: 8),
                        Row(children: [
                          Image.asset('assets/icons/fi-rr-calendar.png'),
                          const SizedBox(width: 4),
                          Text(AppHelper.formatDateTime(event.start),
                              style: TextStyles.date)
                        ]),
                        const SizedBox(height: 4),
                        Row(children: [
                          Image.asset('assets/icons/fi-rr-marker.png',
                              width: 12, height: 12),
                          const SizedBox(width: 4),
                          Text(event.venueTitle ?? "Not Set",
                              style: TextStyles.date)
                        ]),
                      ]))));
        },
        separatorBuilder: (context, index) => const SizedBox(height: 12));
  }
}

class ReviewsPage extends StatefulWidget {
  final EventModel event;
  final VoidCallback goBack;
  const ReviewsPage({required this.event, required this.goBack, super.key});

  @override
  _ReviewsPageState createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  final _anim = ListAnimationTracker();
  late Query query;

  @override
  void initState() {
    super.initState();
    query = FirebaseFirestore.instance
        .collection('events')
        .doc(widget.event.id)
        .collection('reviews')
        .orderBy('created_at', descending: true);
  }

  @override
  Widget build(BuildContext context) {
    return FirestoreListView.separated(
        query: query,
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        loadingBuilder: (context) => const LoadingOverlay(),
        errorBuilder: (context, obj, trace) => const NoDataWidget(),
        emptyBuilder: (context) => const NoDataWidget(text: 'No Reviews'),
        itemBuilder: (context, snapshot) => _anim.wrap(GestureDetector(
            child: ReviewCard(
                event: widget.event,
                review: ReviewModel.fromMap(
                    snapshot.data() as Map<String, dynamic>, snapshot.id),
                showEventName: false))),
        separatorBuilder: (context, index) => const SizedBox(height: 12));
  }
}
