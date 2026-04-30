import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:flutter/material.dart';

typedef ItemBuilder<T> = Widget Function(T item, int index);
typedef FromJson<T> = T Function(Map<String, dynamic> json, String id);

class PaginatedFirestoreListHorizontal<T> extends StatefulWidget {
  final Query query;
  final FromJson<T> fromJson;
  final ItemBuilder<T> itemBuilder;
  final EdgeInsetsGeometry padding;
  final int pageSize;
  final String? noDataString;
  final Widget? separator;
  final double? height;

  /// Optional client-side filter applied AFTER each page is fetched.
  /// Items returning `false` are skipped from the displayed list.
  /// Useful for filters that can't be expressed in a composite Firestore
  /// index (e.g. `is_online` over the public events collection).
  final bool Function(T item)? clientFilter;

  const PaginatedFirestoreListHorizontal({
    super.key,
    required this.query,
    required this.fromJson,
    required this.itemBuilder,
    this.padding = EdgeInsets.zero,
    this.pageSize = 10,
    this.noDataString,
    this.separator,
    this.height,
    this.clientFilter,
  });

  @override
  State<PaginatedFirestoreListHorizontal<T>> createState() =>
      _PaginatedFirestoreListHorizontalState<T>();
}

class _PaginatedFirestoreListHorizontalState<T>
    extends State<PaginatedFirestoreListHorizontal<T>> {
  final ScrollController _scrollController = ScrollController();
  final List<T> _items = [];
  DocumentSnapshot? _lastDoc;
  bool _isLoading = false;
  bool _hasNextPage = true;
  bool _hasError = false;
  bool _isInitialLoad = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetchPage();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      _fetchPage();
    }
  }

  Future<void> _fetchPage() async {
    if (_isLoading || !_hasNextPage) return;

    try {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });

      Query query = widget.query.limit(widget.pageSize);
      if (_lastDoc != null) {
        query = query.startAfterDocument(_lastDoc!);
      }

      final snapshot = await query.get();
      final allItems = snapshot.docs
          .map((doc) =>
              widget.fromJson(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      // Apply client-side filter (e.g. is_online) AFTER fetching the page.
      // This lets us filter on fields without composite indexes.
      final filteredItems = widget.clientFilter == null
          ? allItems
          : allItems.where(widget.clientFilter!).toList();

      if (snapshot.docs.isNotEmpty) {
        _lastDoc = snapshot.docs.last;
      }

      if (mounted) {
        setState(() {
          _items.addAll(filteredItems);
          // Pagination continues based on RAW doc count, not filtered count —
          // otherwise a page where every item was filtered out would
          // incorrectly stop pagination.
          _hasNextPage = snapshot.docs.length == widget.pageSize;
          _isLoading = false;
          _isInitialLoad = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading page: $e');
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
          _isInitialLoad = false;
        });
      }
    }
  }

  @override
  void didUpdateWidget(covariant PaginatedFirestoreListHorizontal<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != oldWidget.query) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    if (mounted) {
      setState(() {
        _items.clear();
        _lastDoc = null;
        _hasNextPage = true;
        _isLoading = false;
        _hasError = false;
        _isInitialLoad = true;
      });
      await _fetchPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitialLoad) {
      return SizedBox(
        height: widget.height,
        child: const Center(child: LoadingOverlay()),
      );
    }

    if (_hasError && _items.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: NoDataWidget(
            text: widget.noDataString ?? 'Error loading data',
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: NoDataWidget(
            text: widget.noDataString ?? 'No Data',
          ),
        ),
      );
    }

    return SizedBox(
      height: widget.height,
      child: ListView.separated(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: widget.padding,
        separatorBuilder: (context, index) =>
            widget.separator ?? const SizedBox(width: 16),
        itemCount: _items.length + (_isLoading ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _items.length) {
            return const SizedBox(
              width: 50,
              child: Center(child: LoadingOverlay()),
            );
          }
          return AnimatedListItem(
            index: index,
            axis: Axis.horizontal,
            child: widget.itemBuilder(_items[index], index),
          );
        },
      ),
    );
  }
}

