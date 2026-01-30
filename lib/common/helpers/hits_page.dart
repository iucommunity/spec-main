import 'package:algoliasearch/algoliasearch.dart';

class HitsPage {
  const HitsPage(this.items, this.pageKey, this.nextPageKey, this.isLastPage);

  final List<String> items;
  final int pageKey;
  final int? nextPageKey;
  final bool isLastPage;

  factory HitsPage.fromResponse(SearchResponse response) {
    final items =
        response.hits.map((item) => item.objectID).toList();
    final isLastPage = response.page! + 1 >= response.nbPages!;
    final nextPageKey = isLastPage ? null : response.page! + 1;
    return HitsPage(items, response.page!, nextPageKey, isLastPage);
  }
}
