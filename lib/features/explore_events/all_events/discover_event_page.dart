import 'dart:math';
import 'package:algoliasearch/algoliasearch.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/algolia_search_client.dart';
import 'package:spectraven/common/helpers/hits_page.dart';
import 'package:spectraven/common/widgets/PaginatedFirestoreListView.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/searchbar_widget.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/features/explore_events/all_events/widgets/discover_bar.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:spectraven/features/explore_events/all_events/widgets/discover_event_item.dart';

class DiscoverEventsPage extends StatefulWidget {
  const DiscoverEventsPage({super.key});

  @override
  _DiscoverEventsPageState createState() => _DiscoverEventsPageState();
}

class _DiscoverEventsPageState extends State<DiscoverEventsPage> {
  // State variables
  late Query query;
  String filter = "";
  bool isFilterActive = false;

  // Location
  final double userLocationLatitude = AuthService.meDetail?.latitude ?? 0;
  final double userLocationLongitude = AuthService.meDetail?.longitude ?? 0;

  // Pagination state
  PagingState<int, EventModel> _pagingState = PagingState(
    hasNextPage: true,
    isLoading: false,
  );

  // Filters
  final Map<String, dynamic> currentFilters = {
    "Location Radius": null,
    'Date Range': null,
    'Price Range': null,
    'Availability': null,
    'Audience': null,
    'Host/Vendor': null
  };

  @override
  void initState() {
    super.initState();
    updateQuery();
  }

  void updateQuery() {
    query = FirebaseFirestore.instance
        .collection('events')
        .where('visibility', isEqualTo: "public")
        .where('status', isEqualTo: 'editable')
        .orderBy('start');

    // Apply Category Filter
    if (currentFilters['Category'] != null) {
      query = query.where('category', isEqualTo: currentFilters['Category']);
    }

    // Apply Date Range Filter
    if (currentFilters['Date Range'] != null) {
      DateTime now = DateTime.now();
      DateTime startDate;
      DateTime endDate;

      switch (currentFilters['Date Range']) {
        case 'Tomorrow':
          startDate = now;
          endDate = DateTime(now.year, now.month, now.day + 1, 23, 59, 59, 999);
          break;
        case 'Next 2 Days':
          startDate = now;
          endDate = DateTime(now.year, now.month, now.day + 2, 23, 59, 59, 999);
          break;
        case 'Next Week':
          final daysUntilNextMonday = (DateTime.monday - now.weekday + 7) % 7;
          final nextMonday = now.add(Duration(days: daysUntilNextMonday));
          final nextSunday = nextMonday.add(Duration(days: 6));
          startDate =
              DateTime(nextMonday.year, nextMonday.month, nextMonday.day);
          endDate = DateTime(nextSunday.year, nextSunday.month, nextSunday.day,
              23, 59, 59, 999);
          break;
        case 'Next Month':
          final nextMonthStart = (now.month < 12)
              ? DateTime(now.year, now.month + 1, 1)
              : DateTime(now.year + 1, 1, 1);
          final afterNextMonthStart = (nextMonthStart.month < 12)
              ? DateTime(nextMonthStart.year, nextMonthStart.month + 1, 1)
              : DateTime(nextMonthStart.year + 1, 1, 1);
          final lastDayOfNextMonth =
              afterNextMonthStart.subtract(Duration(days: 1));
          startDate = nextMonthStart;
          endDate = DateTime(lastDayOfNextMonth.year, lastDayOfNextMonth.month,
              lastDayOfNextMonth.day, 23, 59, 59);
          break;
        default:
          startDate = DateTime.now();
          endDate = DateTime.now().add(const Duration(days: 365));
      }
      query = query
          .where('start', isGreaterThanOrEqualTo: startDate)
          .where('start', isLessThanOrEqualTo: endDate);
    }

    // Apply Location Radius Filter for Firestore
    if (currentFilters['Location Radius'] != null) {
      String distanceString =
          currentFilters['Location Radius'].replaceAll('miles', '').trim();
      double radiusInDegrees = (double.tryParse(distanceString) ?? 50) / 69;
      double latMin = userLocationLatitude - radiusInDegrees;
      double latMax = userLocationLatitude + radiusInDegrees;
      double lonMin = userLocationLongitude -
          (radiusInDegrees / cos(userLocationLatitude * pi / 180));
      double lonMax = userLocationLongitude +
          (radiusInDegrees / cos(userLocationLatitude * pi / 180));
      query = query
          .where('latitude', isGreaterThanOrEqualTo: latMin)
          .where('latitude', isLessThanOrEqualTo: latMax)
          .where('longitude', isGreaterThanOrEqualTo: lonMin)
          .where('longitude', isLessThanOrEqualTo: lonMax);
    }

    setState(() {
      _pagingState = PagingState(hasNextPage: true, isLoading: false);
    });
  }

  Future<void> _onSearch(int pageKey) async {
    try {
      // Try Algolia first
      final response = await AlgoliaHelper.searchClient.searchIndex(
        request: SearchForHits(
          indexName: 'events_index',
          hitsPerPage: 10,
          page: pageKey,
          query: filter.trim(),
          restrictSearchableAttributes: ['name', 'description'],
        ),
      );

      final page = HitsPage.fromResponse(response);
      List<EventModel> items;
      if (page.items.isEmpty) {
        items = [];
      } else {
        items = (await FirebaseFirestore.instance
                .collection('events')
                .where(FieldPath.documentId, whereIn: page.items)
                .orderBy('start')
                .get())
            .docs
            .map((doc) => EventModel.fromMap(doc.data(), doc.id))
            .toList();
      }

      if (mounted) {
        setState(() {
          _pagingState = _pagingState.copyWith(
            pages:
                page.pageKey == 0 ? [items] : [...?_pagingState.pages, items],
            keys: page.pageKey == 0
                ? [page.pageKey]
                : [...?_pagingState.keys, page.pageKey],
            hasNextPage: !page.isLastPage,
            isLoading: false,
          );
        });
      }
    } catch (e) {
      debugPrint('Algolia search error: $e, falling back to Firestore search');
      // Fallback to Firestore prefix search
      await _onFirestoreSearch(pageKey);
    }
  }

  Future<void> _onFirestoreSearch(int pageKey) async {
    try {
      final searchTerm = filter.trim().toLowerCase();
      // Use the base query (which has existing indexes) and filter client-side
      final snapshot = await FirebaseFirestore.instance
          .collection('events')
          .where('visibility', isEqualTo: 'public')
          .where('status', isEqualTo: 'editable')
          .orderBy('start')
          .get();

      final items = snapshot.docs
          .map((doc) => EventModel.fromMap(doc.data(), doc.id))
          .where((event) =>
              event.name.toLowerCase().contains(searchTerm) ||
              event.description.toLowerCase().contains(searchTerm))
          .toList();

      if (mounted) {
        setState(() {
          _pagingState = _pagingState.copyWith(
            pages: [items],
            keys: [0],
            hasNextPage: false,
            isLoading: false,
          );
        });
      }
    } catch (e) {
      debugPrint('Firestore search error: $e');
      if (mounted) {
        setState(() {
          _pagingState = _pagingState.copyWith(error: e, isLoading: false);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: const GlassAppBar(title: "Discover"),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              children: [
                _buildSearchBar(),
                const SizedBox(height: 12),
                DiscoverEventBar(
                  onFilterChanged: _handleFilterChanged,
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _buildEventList(),
                ),
              ],
            ),
          ),
        ),
    );
  }

  Widget _buildSearchBar() {
    return SearchbarWidget(
      onStop: () {
        setState(() {
          isFilterActive = false;
        });
      },
      onFilterTap: (query) {
        setState(() {
          filter = query.trim();
          _pagingState = PagingState(hasNextPage: true, isLoading: false);
          if (!isFilterActive) {
            isFilterActive = true;
          }
        });
      },
      onMapTap: () {
        context.push('/explore_events/map');
      },
    );
  }

  void _handleFilterChanged(Map<String, String?> filters) {
    setState(() {
      currentFilters.addAll(filters);
      _pagingState = PagingState(hasNextPage: true, isLoading: false);
    });
    updateQuery();
  }

  Widget _buildEventList() {
    return RepaintBoundary(
      child: isFilterActive ? _buildSearchResultsList() : _buildFirestoreList(),
    );
  }

  Widget _buildSearchResultsList() {
    return PagedListView<int, EventModel>.separated(
      padding: EdgeInsets.zero,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      state: _pagingState,
      fetchNextPage: () {
        _onSearch((_pagingState.keys?.last ?? -1) + 1);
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
          newPageProgressIndicatorBuilder: (context) => const LoadingOverlay(),
          itemBuilder: (context, event, index) => AnimatedListItem(
                index: index,
                child: GestureDetector(
                  onTap: () {
                    context.push('/my_events/${event.id}');
                  },
                  child: DiscoverEventItem(event: event),
                ),
              )),
    );
  }

  bool _matchesPriceFilter(EventModel event) {
    final priceFilter = currentFilters['Price Range'];
    if (priceFilter == null) return true;

    final firstPrice = event.tickets.isNotEmpty
        ? (event.tickets.first.price ?? 0)
        : 0.0;
    final isFree = event.payType == null ||
        event.payType == 'Free' ||
        event.tickets.isEmpty ||
        firstPrice == 0;

    switch (priceFilter) {
      case 'Free':
        return isFree;
      case '\$0 - \$50':
        return firstPrice <= 50;
      case '\$50 - \$100':
        return firstPrice >= 50 && firstPrice <= 100;
      case '\$100 - \$200':
        return firstPrice >= 100 && firstPrice <= 200;
      case '\$200 - \$500':
        return firstPrice >= 200 && firstPrice <= 500;
      case '+\$500':
        return firstPrice > 500;
      default:
        return true;
    }
  }

  Widget _buildFirestoreList() {
    return PaginatedFirestoreListView(
      query: query,
      fromJson: (data, id) => EventModel.fromMap(data, id),
      itemBuilder: (event, index) {
        if (!_matchesPriceFilter(event)) return const SizedBox.shrink();
        return GestureDetector(
            onTap: () {
              context.push('/explore_events/${event.id}');
            },
            child: DiscoverEventItem(event: event));
      },
    );
  }
}
