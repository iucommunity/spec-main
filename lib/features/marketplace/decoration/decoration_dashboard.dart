import 'package:algoliasearch/algoliasearch.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/algolia_search_client.dart';

import 'package:spectraven/common/widgets/PaginatedFirestoreListView.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/searchbar_widget.dart';
import 'package:spectraven/core/models/decoration_model.dart';
import 'package:spectraven/common/helpers/hits_page.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/features/marketplace/decoration/decoration_item.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

class MarketplaceDecoration extends StatefulWidget {
  const MarketplaceDecoration({super.key});

  @override
  _MarketplaceDecorationState createState() => _MarketplaceDecorationState();
}

class _MarketplaceDecorationState extends State<MarketplaceDecoration> {
  PagingState<int, DecorationModel> _pagingState = PagingState(
    hasNextPage: true,
    isLoading: false,
  );
  String filter = "";
  bool isFiltering = false;

  Query query =
      FirebaseFirestore.instance.collection('decorations').orderBy('title');
  Future<void> _onSearch(int pageKey) async {
    try {
      final response = await AlgoliaHelper.searchClient.searchIndex(
        request: SearchForHits(
          indexName: 'decorations_index',
          hitsPerPage: 10,
          page: pageKey,
          query: filter,
          restrictSearchableAttributes: ['title'],
        ),
      );
      final page = HitsPage.fromResponse(response);
      List<DecorationModel> items;
      if (page.items.isEmpty) {
        items = [];
      } else {
        items = (await FirebaseFirestore.instance
                .collection('decorations')
                .where(FieldPath.documentId, whereIn: page.items)
                .orderBy('title')
                .get())
            .docs
            .map((doc) => DecorationModel.fromMap(doc.data(), doc.id))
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
      print(e);
      if (mounted) {
        setState(() => _pagingState = _pagingState.copyWith(error: e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: AppBar(
          title: const Text('Decorations',
              style: TextStyle(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
        ),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SearchbarWidget(
                placeholder: 'Search for decorations',
                onStop: () {
                  setState(() {
                    isFiltering = false;
                  });
                },
                onFilterTap: (query) async {
                  filter = query.trim();
                  setState(() {
                    _pagingState =
                        PagingState(hasNextPage: true, isLoading: false);
                  });
                  if (!isFiltering) {
                    setState(() {
                      isFiltering = true;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              Expanded(
                child: !isFiltering
                    ? PaginatedFirestoreListView(
                        query: query,
                        fromJson: (json, id) =>
                            DecorationModel.fromMap(json, id),
                        noDataString: 'No Decorations',
                        itemBuilder: (item, index) => DecorationItem(
                          decoration: item,
                          onTap: () {
                            context.push('/marketplace/decorations/${item.id}');
                          },
                        ),
                      )
                    : PagedListView<int, DecorationModel>.separated(
                        padding: EdgeInsets.only(bottom: 0),
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 12),
                        state: _pagingState,
                        fetchNextPage: () {
                          _onSearch((_pagingState.keys?.last ?? -1) + 1);
                        },
                        builderDelegate:
                            PagedChildBuilderDelegate<DecorationModel>(
                          noItemsFoundIndicatorBuilder: (_) =>
                              const NoDataWidget(text: 'No Decorations'),
                          firstPageErrorIndicatorBuilder: (context) =>
                              const NoDataWidget(
                                  text: 'Error loading decorations'),
                          newPageErrorIndicatorBuilder: (context) =>
                              const NoDataWidget(
                                  text: 'Error loading decorations'),
                          firstPageProgressIndicatorBuilder: (context) =>
                              const LoadingOverlay(),
                          newPageProgressIndicatorBuilder: (context) =>
                              const LoadingOverlay(),
                          itemBuilder: (_, item, __) => DecorationItem(
                            decoration: item,
                            onTap: () {
                              context
                                  .push('/marketplace/decorations/${item.id}');
                            },
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ));
  }
}
