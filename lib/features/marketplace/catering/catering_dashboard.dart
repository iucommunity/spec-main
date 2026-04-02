import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/loading_bar.dart';

import 'package:spectraven/common/widgets/PaginatedFirestoreListView.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/searchbar_widget.dart';
import 'package:spectraven/core/models/catering_model.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/features/marketplace/catering/catering_item.dart';

class MarketplaceCatering extends StatefulWidget {
  const MarketplaceCatering({super.key});

  @override
  _MarketplaceCateringState createState() => _MarketplaceCateringState();
}

class _MarketplaceCateringState extends State<MarketplaceCatering> {
  String filter = "";
  bool isFiltering = false;
  List<CateringModel> _searchResults = [];
  bool _isSearching = false;
  List<CateringModel>? _allCaterings;

  Query query =
      FirebaseFirestore.instance.collection('caterings').orderBy('title');

  Future<void> _onSearch() async {
    final searchTerm = filter.toLowerCase();

    // If we already have cached data, filter locally
    if (_allCaterings != null) {
      setState(() {
        _searchResults = _allCaterings!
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
          .collection('caterings')
          .orderBy('title')
          .get();

      _allCaterings = snapshot.docs
          .map((doc) => CateringModel.fromMap(doc.data(), doc.id))
          .toList();

      if (mounted) {
        setState(() {
          _searchResults = _allCaterings!
              .where((item) =>
                  item.title.toLowerCase().contains(searchTerm) ||
                  item.description.toLowerCase().contains(searchTerm))
              .toList();
          _isSearching = false;
        });
      }
    } catch (e) {
      debugPrint('Catering search error: $e');
      if (mounted) setState(() => _isSearching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: AppBar(
          title: const Text('Catering',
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
                placeholder: 'Search for catering',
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
                  context.push('/marketplace/caterings/map');
                },
              ),
              const SizedBox(height: 16),
              Expanded(
                child: !isFiltering
                    ? PaginatedFirestoreListView(
                        query: query,
                        fromJson: (json, id) =>
                            CateringModel.fromMap(json, id),
                        noDataString: 'No Catering',
                        itemBuilder: (item, index) => CateringItem(
                          catering: item,
                          onTap: () {
                            context
                                .push('/marketplace/caterings/${item.id}');
                          },
                        ),
                      )
                    : _isSearching
                        ? const LoadingOverlay()
                        : _searchResults.isEmpty
                            ? const NoDataWidget(text: 'No Catering')
                            : ListView.separated(
                                padding: EdgeInsets.zero,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemCount: _searchResults.length,
                                itemBuilder: (_, index) => CateringItem(
                                  catering: _searchResults[index],
                                  onTap: () {
                                    context.push(
                                        '/marketplace/caterings/${_searchResults[index].id}');
                                  },
                                ),
                              ),
              ),
            ],
          ),
        ));
  }
}
