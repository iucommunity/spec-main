import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/loading_bar.dart';

import 'package:spectraven/common/widgets/PaginatedFirestoreListView.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/searchbar_widget.dart';
import 'package:spectraven/core/models/decoration_model.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/features/marketplace/decoration/decoration_item.dart';

class MarketplaceDecoration extends StatefulWidget {
  const MarketplaceDecoration({super.key});

  @override
  _MarketplaceDecorationState createState() => _MarketplaceDecorationState();
}

class _MarketplaceDecorationState extends State<MarketplaceDecoration> {
  String filter = "";
  bool isFiltering = false;
  List<DecorationModel> _searchResults = [];
  bool _isSearching = false;
  List<DecorationModel>? _allDecorations;

  Query query =
      FirebaseFirestore.instance.collection('decorations').orderBy('title');

  Future<void> _onSearch() async {
    final searchTerm = filter.toLowerCase();

    // If we already have cached data, filter locally
    if (_allDecorations != null) {
      setState(() {
        _searchResults = _allDecorations!
            .where((item) =>
                item.title.toLowerCase().contains(searchTerm) ||
                item.description.toLowerCase().contains(searchTerm))
            .toList();
      });
      return;
    }

    setState(() => _isSearching = true);
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('decorations')
          .orderBy('title')
          .get();

      _allDecorations = snapshot.docs
          .map((doc) => DecorationModel.fromMap(doc.data(), doc.id))
          .toList();

      if (mounted) {
        setState(() {
          _searchResults = _allDecorations!
              .where((item) =>
                  item.title.toLowerCase().contains(searchTerm) ||
                  item.description.toLowerCase().contains(searchTerm))
              .toList();
          _isSearching = false;
        });
      }
    } catch (e) {
      debugPrint('Decoration search error: $e');
      if (mounted) setState(() => _isSearching = false);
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
                    _searchResults = [];
                  });
                },
                onFilterTap: (query) {
                  filter = query.trim();
                  if (!isFiltering) {
                    setState(() => isFiltering = true);
                  }
                  _onSearch();
                },
                onMapTap: () {
                  context.push('/marketplace/decorations/map');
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
                            context
                                .push('/marketplace/decorations/${item.id}');
                          },
                        ),
                      )
                    : _isSearching
                        ? const LoadingOverlay()
                        : _searchResults.isEmpty
                            ? const NoDataWidget(text: 'No Decorations')
                            : ListView.separated(
                                padding: EdgeInsets.zero,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemCount: _searchResults.length,
                                itemBuilder: (_, index) => DecorationItem(
                                  decoration: _searchResults[index],
                                  onTap: () {
                                    context.push(
                                        '/marketplace/decorations/${_searchResults[index].id}');
                                  },
                                ),
                              ),
              ),
            ],
          ),
        ));
  }
}
