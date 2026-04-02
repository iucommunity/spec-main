import 'package:algoliasearch/algoliasearch.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/algolia_search_client.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/helpers/hits_page.dart';
import 'package:spectraven/common/helpers/reown_helper.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/models/user_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:spectraven/features/my_events/widgets/myevents_event_item.dart';
import 'package:spectraven/common/widgets/dismissible_guide.dart';
import 'package:spectraven/features/my_events/widgets/no_events_widget.dart';
import 'package:spectraven/features/my_events/widgets/segmented_tab.dart';

class MyEventsPage extends StatefulWidget {
  const MyEventsPage({super.key});

  @override
  _MyEventsPageState createState() => _MyEventsPageState();
}

class _MyEventsPageState extends State<MyEventsPage> {
  final _anim = ListAnimationTracker();
  PagingState<int, EventModel> _eventPagingState = PagingState(
    hasNextPage: true,
    isLoading: false,
  );
  String filter = "";
  bool isFiltering = false;
  int curTab = 0;
  Query<Map<String, dynamic>> events = FirebaseFirestore.instance
      .collection('events')
      .where('user_id', isEqualTo: AuthService.me?.uid ?? '')
      .where('status', isEqualTo: 'editable')
      .orderBy('start', descending: true);
  Future<void> _onSearchEvents(int pageKey) async {
    try {
      final response = await AlgoliaHelper.searchClient.searchIndex(
          request: SearchForHits(
              indexName: 'events_index',
              hitsPerPage: 10,
              page: pageKey,
              query: filter,
              filters: 'status:editable AND user_id:${AuthService.me?.uid}',
              restrictSearchableAttributes: ['name', 'description']));
      final page = HitsPage.fromResponse(response);
      List<EventModel> items;
      if (page.items.isEmpty) {
        items = [];
      } else {
        items = (await FirebaseFirestore.instance
                .collection('events')
                .where(FieldPath.documentId, whereIn: page.items)
                .orderBy('start', descending: true)
                .get())
            .docs
            .map((doc) => EventModel.fromMap(doc.data(), doc.id))
            .toList();
      }
      if (mounted) {
        setState(() {
          _eventPagingState = _eventPagingState.copyWith(
            pages: page.pageKey == 0
                ? [items]
                : [...?_eventPagingState.pages, items],
            keys: page.pageKey == 0
                ? [page.pageKey]
                : [...?_eventPagingState.keys, page.pageKey],
            hasNextPage: !page.isLastPage,
            isLoading: false,
          );
        });
      }
    } catch (e) {
      debugPrint('Events page error: $e');
      if (mounted) {
        setState(
            () => _eventPagingState = _eventPagingState.copyWith(error: e));
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((duration) {
      AppHelper.setShowLoading(true);
      FirebaseFirestore.instance
          .collection('users')
          .doc(AuthService.me!.uid)
          .get()
          .then((snapshot) {
        AppHelper.setShowLoading(false);
        if (!mounted) return;
        if (!snapshot.exists || snapshot.data() == null) {
          context.push('/profile_complete');
          return;
        }
        AuthService.meDetail =
            UserModel.fromJson(snapshot.data()!, snapshot.id);
        if (AuthService.meDetail!.profileCompleted == false) {
          context.push('/profile_complete');
        }
      }, onError: (e) {
        AppHelper.setShowLoading(false);
        if (!mounted) return;
        AppHelper.showAlert(
            context: context, content: 'Failed to get user info');
      });
    });
    ReownHelper().initializeAppKit(context);
  }

  @override
  void dispose() {
    super.dispose();
    ReownHelper().dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
          child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Events',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          SegmentedTab(
            tabs: const ["UPCOMING", "PAST EVENTS"],
            currentIndex: curTab,
            onTabSelected: (index) {
              setState(() {
                curTab = index;
                events = curTab == 0
                    ? FirebaseFirestore.instance
                        .collection('events')
                        .where('user_id',
                            isEqualTo: AuthService.me?.uid ?? '')
                        .where('status', isEqualTo: 'editable')
                        .orderBy('start', descending: true)
                    : FirebaseFirestore.instance
                        .collection('events')
                        .where('user_id',
                            isEqualTo: AuthService.me?.uid ?? '')
                        .where('status', whereIn: [
                            'finished',
                            'cancelled',
                            'payout_pending'
                          ])
                        .orderBy('start', descending: true);
              });
            },
          ),
          const SizedBox(height: 16),
          Expanded(
            child: !isFiltering
                ? FirestoreListView.separated(
                    query: events,
                    shrinkWrap: true,
                    loadingBuilder: (context) => const LoadingOverlay(),
                    errorBuilder: (context, obj, trace) =>
                        const NoDataWidget(text: "Error"),
                    emptyBuilder: (context) => Column(
                      children: [
                        DismissibleGuide(
                          storageKey: curTab == 0
                              ? 'guide_upcoming_events'
                              : 'guide_past_events',
                          icon: curTab == 0
                              ? Icons.event_available_rounded
                              : Icons.history_rounded,
                          title: curTab == 0
                              ? 'Your Upcoming Events'
                              : 'Your Past Events',
                          description: curTab == 0
                              ? 'Events you create or organize will appear here. Tap the + button to create your first event and start inviting guests.'
                              : 'Once your events have ended, they\'ll move here. You can review past event details, attendee lists, and performance.',
                        ),
                        const Expanded(
                          child: Center(child: NoEventsWidget()),
                        ),
                      ],
                    ),
                    itemBuilder: (context, snapshot) => _anim.wrap(GestureDetector(
                      onTap: () {
                        context.push('/my_events/${snapshot.id}');
                      },
                      child: MyEventsEventItem(
                        event: EventModel.fromMap(snapshot.data(), snapshot.id),
                      ),
                    )),
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                  )
                : PagedListView<int, EventModel>.separated(
                    padding: EdgeInsets.only(bottom: 0),
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    state: _eventPagingState,
                    fetchNextPage: () {
                      _onSearchEvents((_eventPagingState.keys?.last ?? -1) + 1);
                    },
                    builderDelegate: PagedChildBuilderDelegate<EventModel>(
                      noItemsFoundIndicatorBuilder: (_) =>
                          const NoDataWidget(text: 'No Events'),
                      firstPageErrorIndicatorBuilder: (context) =>
                          const NoDataWidget(text: 'Error loading events'),
                      newPageErrorIndicatorBuilder: (context) =>
                          const NoDataWidget(text: 'Error loading events'),
                      firstPageProgressIndicatorBuilder: (context) =>
                          const LoadingOverlay(),
                      newPageProgressIndicatorBuilder: (context) =>
                          const LoadingOverlay(),
                      itemBuilder: (_, item, index) => AnimatedListItem(
                        index: index,
                        child: GestureDetector(
                          onTap: () {
                            context.push('/my_events/${item.id}');
                          },
                          child: MyEventsEventItem(event: item),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    ));
  }
}
