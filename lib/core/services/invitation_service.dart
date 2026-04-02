import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/core/services/auth_service.dart';

class InvitationService {
  static updateInviationsStatus(String eventId, bool accept) async {
    final uid = AuthService.me?.uid;
    if (uid == null) {
      throw Exception('User must be authenticated to update invitation status');
    }
    await FirebaseFirestore.instance
        .collection('events')
        .doc(eventId)
        .collection('invitations')
        .doc(uid)
        .update({'attending_status': accept ? 'Attending' : 'Not Attending'});
  }
}
