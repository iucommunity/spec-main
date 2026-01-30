import 'package:algoliasearch/algoliasearch.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
class AlgoliaHelper {
  static final AlgoliaHelper _instance = AlgoliaHelper._internal();
  factory AlgoliaHelper() => _instance;
  AlgoliaHelper._internal();

  static final SearchClient searchClient = SearchClient(
    appId: dotenv.env["ALGOLIA_APP_ID"] ?? '',
    apiKey: dotenv.env["ALGOLIA_SEARCH_KEY"] ?? '',
  );
}
