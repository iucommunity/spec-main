import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/core/services/auth_service.dart';

class InvitationService {
  static updateInviationsStatus(String eventId, bool accept) async {
    await FirebaseFirestore.instance
        .collection('events')
        .doc(eventId)
        .collection('invitations')
        .doc(AuthService.me!.uid)
        .update({'attending_status': accept ? 'Attending' : 'Not Attending'});  
  }
}
