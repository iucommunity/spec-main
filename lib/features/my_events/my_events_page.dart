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

class _MyEventsPageState extends State<MyEventsPage>
    with SingleTickerProviderStateMixin {
  final _anim = ListAnimationTracker();
  late final TabController _tabController;
  PagingState<int, EventModel> _eventPagingState = PagingState(
    hasNextPage: true,
    isLoading: false,
  );
  String filter = "";
  bool isFiltering = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
  void dispose() {
    _tabController.dispose();
    ReownHelper().dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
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
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicator: BoxDecoration(
                      gradient: AppGradients.primary,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      boxShadow: AppEffects.glowShadow,
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    labelColor: Colors.white,
                    unselectedLabelColor: AppColors.textSecondary,
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.5,
                    ),
                    splashFactory: NoSplash.splashFactory,
                    overlayColor: WidgetStateProperty.all(Colors.transparent),
                    padding: const EdgeInsets.all(3),
                    tabs: const [
                      Tab(text: 'UPCOMING'),
                      Tab(text: 'PAST EVENTS'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _EventListTab(
                  status: 'editable',
                  tabIndex: 0,
                  isFiltering: isFiltering,
                ),
                _EventListTab(
                  status: 'past',
                  tabIndex: 1,
                  isFiltering: isFiltering,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EventListTab extends StatelessWidget {
  final String status;
  final int tabIndex;
  final bool isFiltering;

  const _EventListTab({
    required this.status,
    required this.tabIndex,
    required this.isFiltering,
  });

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.me?.uid ?? '';
    final query = status == 'editable'
        ? FirebaseFirestore.instance
            .collection('events')
            .where('user_id', isEqualTo: uid)
            .where('status', isEqualTo: 'editable')
            .orderBy('start', descending: true)
        : FirebaseFirestore.instance
            .collection('events')
            .where('user_id', isEqualTo: uid)
            .where('status', whereIn: ['finished', 'cancelled', 'payout_pending'])
            .orderBy('start', descending: true);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: FirestoreListView.separated(
        query: query,
        shrinkWrap: true,
        loadingBuilder: (context) => const LoadingOverlay(),
        errorBuilder: (context, obj, trace) =>
            const NoDataWidget(text: "Error"),
        emptyBuilder: (context) => Column(
          children: [
            DismissibleGuide(
              storageKey: status == 'editable'
                  ? 'guide_upcoming_events'
                  : 'guide_past_events',
              icon: status == 'editable'
                  ? Icons.event_available_rounded
                  : Icons.history_rounded,
              title: status == 'editable'
                  ? 'Your Upcoming Events'
                  : 'Your Past Events',
              description: status == 'editable'
                  ? 'Events you create or organize will appear here. Tap the + button to create your first event and start inviting guests.'
                  : 'Once your events have ended, they\'ll move here. You can review past event details, attendee lists, and performance.',
            ),
            const Expanded(
              child: Center(child: NoEventsWidget()),
            ),
          ],
        ),
        itemBuilder: (context, snapshot) => GestureDetector(
          onTap: () {
            context.push('/my_events/${snapshot.id}');
          },
          child: MyEventsEventItem(
            event: EventModel.fromMap(snapshot.data(), snapshot.id),
          ),
        ),
        separatorBuilder: (context, index) => const SizedBox(height: 12),
      ),
    );
  }
}
