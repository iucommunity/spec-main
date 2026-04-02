import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/loading_bar.dart';

import 'package:spectraven/common/widgets/PaginatedFirestoreListView.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/searchbar_widget.dart';
import 'package:spectraven/core/models/venue_model.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/features/marketplace/venue/venue_item.dart';

class MarketplaceVenue extends StatefulWidget {
  const MarketplaceVenue({super.key});

  @override
  _MarketplaceVenueState createState() => _MarketplaceVenueState();
}

class _MarketplaceVenueState extends State<MarketplaceVenue> {
  String filter = "";
  bool isFiltering = false;
  List<VenueModel> _searchResults = [];
  bool _isSearching = false;
  List<VenueModel>? _allVenues;

  Query query =
      FirebaseFirestore.instance.collection('venues').orderBy('title');

  Future<void> _onSearch() async {
    final searchTerm = filter.toLowerCase();

    // If we already have cached data, filter locally
    if (_allVenues != null) {
      setState(() {
        _searchResults = _allVenues!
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
          .collection('venues')
          .orderBy('title')
          .get();

      _allVenues = snapshot.docs
          .map((doc) => VenueModel.fromMap(doc.data(), doc.id))
          .toList();

      if (mounted) {
        setState(() {
          _searchResults = _allVenues!
              .where((item) =>
                  item.title.toLowerCase().contains(searchTerm) ||
                  item.description.toLowerCase().contains(searchTerm))
              .toList();
          _isSearching = false;
        });
      }
    } catch (e) {
      debugPrint('Venue search error: $e');
      if (mounted) setState(() => _isSearching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: AppBar(
          title: const Text('Venues',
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
                placeholder: 'Search for venues',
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
                  context.push('/marketplace/venues/map');
                },
              ),
              const SizedBox(height: 16),
              Expanded(
                child: !isFiltering
                    ? PaginatedFirestoreListView(
                        query: query,
                        fromJson: (json, id) => VenueModel.fromMap(json, id),
                        noDataString: 'No Venues',
                        itemBuilder: (item, index) => VenueItem(
                          venue: item,
                          onTap: () {
                            context.push('/marketplace/venues/${item.id}');
                          },
                        ),
                      )
                    : _isSearching
                        ? const LoadingOverlay()
                        : _searchResults.isEmpty
                            ? const NoDataWidget(text: 'No Venues')
                            : ListView.separated(
                                padding: EdgeInsets.zero,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemCount: _searchResults.length,
                                itemBuilder: (_, index) => VenueItem(
                                  venue: _searchResults[index],
                                  onTap: () {
                                    context.push(
                                        '/marketplace/venues/${_searchResults[index].id}');
                                  },
                                ),
                              ),
              ),
            ],
          ),
        ));
  }
}
