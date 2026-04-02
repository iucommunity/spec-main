import 'package:algoliasearch/algoliasearch.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/algolia_search_client.dart';
import 'package:spectraven/common/helpers/hits_page.dart';
import 'package:spectraven/common/widgets/PaginatedFirestoreListView.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/searchbar_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/core/models/user_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';

class ExploreUsersPage extends StatefulWidget {
  const ExploreUsersPage({super.key});

  @override
  State<ExploreUsersPage> createState() => _ExploreUsersPageState();
}

class _ExploreUsersPageState extends State<ExploreUsersPage> {
  late Query query;
  String searchQuery = '';
  bool isSearching = false;
  bool isFilterActive = false;
  PagingState<int, UserModel> _pagingState = PagingState(
    hasNextPage: true,
    isLoading: false,
  );

  @override
  void initState() {
    super.initState();
    query = FirebaseFirestore.instance
        .collection('users')
        .where('profile_completed', isEqualTo: true);
  }

  void _updateQuery(String queryText) {
    setState(() {
      searchQuery = queryText;
      if (queryText.isEmpty) {
        isFilterActive = false;
        query = FirebaseFirestore.instance
            .collection('users')
            .where('profile_completed', isEqualTo: true);
      } else {
        isFilterActive = true;
        _pagingState = PagingState(hasNextPage: true, isLoading: false);
      }
    });
  }

  Future<void> _onSearch(int pageKey) async {
    if (isSearching) return;
    isSearching = true;
    try {
      setState(() {
        _pagingState = _pagingState.copyWith(isLoading: true);
      });

      final response = await AlgoliaHelper.searchClient.searchIndex(
        request: SearchForHits(
          indexName: 'users',
          hitsPerPage: 10,
          page: pageKey,
          query: searchQuery.trim(),
          restrictSearchableAttributes: const [
            'first_name',
            'last_name',
          ],
        ),
      );

      final page = HitsPage.fromResponse(response);
      List<UserModel> items;
      if (page.items.isEmpty) {
        items = [];
      } else {
        items = (await FirebaseFirestore.instance
                .collection('users')
                .where(FieldPath.documentId, whereIn: page.items)
                .where('profile_completed', isEqualTo: true)
                .get())
            .docs
            .map((doc) => UserModel.fromJson(doc.data(), doc.id))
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
      debugPrint('Algolia user search error: $e');
      if (mounted) {
        setState(() {
          _pagingState = _pagingState.copyWith(error: e, isLoading: false);
        });
      }
    }
    isSearching = false;
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: AppBar(
          title: const Text("Explore Users",
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
        ),
        body: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Column(
              spacing: 16,
              children: [
                SearchbarWidget(
                  placeholder: 'Search users',
                  onFilterTap: _updateQuery,
                  onStop: () {
                    _updateQuery('');
                  },
                ),
                Expanded(
                  child: RepaintBoundary(
                    child: isFilterActive
                        ? _buildSearchResultsList()
                        : _buildFirestoreList(),
                  ),
                ),
              ],
            )));
  }

  Widget _buildSearchResultsList() {
    return PagedListView<int, UserModel>.separated(
      padding: EdgeInsets.zero,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      state: _pagingState,
      fetchNextPage: () {
        _onSearch((_pagingState.keys?.last ?? -1) + 1);
      },
      builderDelegate: PagedChildBuilderDelegate<UserModel>(
        noItemsFoundIndicatorBuilder: (_) =>
            const NoDataWidget(text: 'No Users Found'),
        firstPageErrorIndicatorBuilder: (context) =>
            const NoDataWidget(text: 'Error loading users'),
        newPageErrorIndicatorBuilder: (context) =>
            const NoDataWidget(text: 'Error loading users'),
        firstPageProgressIndicatorBuilder: (context) => const LoadingOverlay(),
        newPageProgressIndicatorBuilder: (context) => const LoadingOverlay(),
        itemBuilder: (context, user, index) {
          if (user.id == AuthService.me!.uid) {
            return const SizedBox.shrink();
          }
          return AnimatedListItem(
              index: index,
              child: GestureDetector(
                onTap: () {
                  context.push('browse_profile/${user.id}');
                },
                child: _UserTile(user: user)));
        },
      ),
    );
  }

  Widget _buildFirestoreList() {
    return PaginatedFirestoreListView<UserModel>(
      query: query,
      fromJson: (data, id) => UserModel.fromJson(data, id),
      noDataString: 'No Users Found',
      padding: EdgeInsets.zero,
      bottomPadding: 0,
      itemBuilder: (user, index) {
        if (user.id == AuthService.me!.uid) {
          return const SizedBox.shrink();
        }
        return GestureDetector(
            onTap: () {
              context.push('/browse_profile/${user.id}');
            },
            child: _UserTile(user: user));
      },
    );
  }
}

class _UserTile extends StatelessWidget {
  final UserModel user;
  const _UserTile({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: ListTile(
        leading: AvatarWidget(
          avatarUrl: user.avatarUrl,
          name: user.firstName,
        ),
        title: Text(
          '${user.firstName} ${user.lastName}'.trim(),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          user.phoneNumber,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
