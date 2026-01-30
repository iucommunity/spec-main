// Define the service
import 'package:cloud_functions/cloud_functions.dart';

class YeboAiService {
  Future<Map<String, dynamic>?> sendMessage(String input, List<String> images) async {
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('getYeboAnswer')
          .call({'input': input, 'images': images});
      return result.data as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> initializeChat() async {
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('getInitialState')
          .call();
      return result.data as Map<String, dynamic>;
    } catch (e) {
      print(e);
      return null;
    }
  }
}
