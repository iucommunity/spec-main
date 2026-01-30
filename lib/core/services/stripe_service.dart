import 'package:cloud_functions/cloud_functions.dart';

class StripeService {
  StripeService._();

  static final StripeService instance = StripeService._();
  Future<dynamic> createPaymentIntent(
      String eventId, int ticketId, int quantity, String docId) async {
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('createPaymentIntent')
          .call({
        'eventId': eventId,
        'ticketId': ticketId,
        'quantity': quantity,
        'newDocId': docId
      });
      return result.data;
    } catch (e) {
      return null;
    }
  }
}
