import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:flutter/material.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

typedef ItemBuilder<T> = Widget Function(T item, int index);
typedef FromJson<T> = T Function(Map<String, dynamic> json, String id);

class PaginatedFirestoreListView<T> extends StatefulWidget {
  final Query query;
  final FromJson<T> fromJson;
  final ItemBuilder<T> itemBuilder;
  final EdgeInsetsGeometry padding;
  final double bottomPadding;
  final int pageSize;
  final String? noDataString;
  final Widget? separator;
  final Color? refreshColor;

  const PaginatedFirestoreListView({
    super.key,
    required this.query,
    required this.fromJson,
    required this.itemBuilder,
    this.padding = const EdgeInsets.all(16),
    this.bottomPadding = 0,
    this.pageSize = 10,
    this.noDataString,
    this.separator,
    this.refreshColor,
  });

  @override
  State<PaginatedFirestoreListView<T>> createState() =>
      _PaginatedFirestoreListViewState<T>();
}

class _PaginatedFirestoreListViewState<T>
    extends State<PaginatedFirestoreListView<T>> {
  PagingState<int, T> _pagingState = PagingState(
    hasNextPage: true,
    isLoading: false,
  );
  DocumentSnapshot? _lastDoc;

  @override
  void initState() {
    super.initState();
    _fetchPage(0); // Initial fetch
  }

  Future<void> _fetchPage(int pageKey) async {
    if (_pagingState.isLoading || !_pagingState.hasNextPage) return;

    try {
      setState(() {
        _pagingState = _pagingState.copyWith(isLoading: true);
      });

      Query query = widget.query.limit(widget.pageSize);
      if (_lastDoc != null) {
        query = query.startAfterDocument(_lastDoc!);
      }

      final snapshot = await query.get();
      final newItems = snapshot.docs
          .map((doc) =>
              widget.fromJson(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
          print(snapshot.docs.map((doc)=>doc.id));
      if (snapshot.docs.isNotEmpty) {
        _lastDoc = snapshot.docs.last;
      }

      if (mounted) {
        setState(() {
          _pagingState = _pagingState.copyWith(
            pages:
                pageKey == 0 ? [newItems] : [...?_pagingState.pages, newItems],
            keys: pageKey == 0 ? [pageKey] : [...?_pagingState.keys, pageKey],
            hasNextPage: newItems.length == widget.pageSize,
            isLoading: false,
          );
        });
      }
    } catch (e) {
      debugPrint('Error loading page: $e');
      if (mounted) {
        setState(() {
          _pagingState = _pagingState.copyWith(error: e, isLoading: false);
        });
      }
    }
  }

  @override
  void didUpdateWidget(covariant PaginatedFirestoreListView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != oldWidget.query) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    if (mounted) {
      setState(() {
        _pagingState = PagingState(hasNextPage: true, isLoading: false);
        _lastDoc = null;
      });
      await _fetchPage(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: widget.refreshColor,
      onRefresh: _refresh,
      child: PagedListView<int, T>.separated(
        padding: EdgeInsets.only(bottom: widget.bottomPadding),
        separatorBuilder: (context, index) =>
            widget.separator ?? const SizedBox(height: 12),
        state: _pagingState,
        fetchNextPage: () {
          _fetchPage((_pagingState.keys?.last ?? -1) + 1);
        },
        builderDelegate: PagedChildBuilderDelegate<T>(
          noItemsFoundIndicatorBuilder: (_) =>
              NoDataWidget(text: widget.noDataString ?? 'No Data'),
          firstPageErrorIndicatorBuilder: (context) =>
              NoDataWidget(text: widget.noDataString ?? 'Error loading data'),
          newPageErrorIndicatorBuilder: (context) => NoDataWidget(
              text: widget.noDataString ?? 'Error loading more data'),
          firstPageProgressIndicatorBuilder: (context) =>
              const LoadingOverlay(),
          newPageProgressIndicatorBuilder: (context) => const LoadingOverlay(),
          itemBuilder: (context, item, index) => AnimatedListItem(
              index: index,
              child: widget.itemBuilder(item, index),
            ),
        ),
      ),
    );
  }
}
