import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/widgets/chatview/chatview.dart';
import 'package:spectraven/core/services/auth_service.dart';

class ChatService {
  static addMessage(String roomId, String contactId, Message message) async {
    final docRef =
        FirebaseFirestore.instance.collection('chatrooms').doc(roomId);
    final messageRef = docRef.collection('messages').doc();
    final recipientStatsRef =
        FirebaseFirestore.instance.collection('realtime_data').doc(contactId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) return;

      List<dynamic> usersInfo = List.from(snapshot.get('users_info'));
      for (var user in usersInfo) {
        if (user['id'] == contactId) {
          user['unread_count'] = (user['unread_count'] ?? 0) + 1;
        }
      }

      transaction.set(messageRef, message.toJson());
      transaction.update(docRef, {
        'last_message': {
          'message': message.message,
          'created_at': message.createdAt,
          'sentBy': message.sentBy,
          'message_type': message.messageType.name,
        },
        'users_info': usersInfo,
      });

      // CRITICAL: set + merge: true handles the "shit, the doc doesn't exist" case
      transaction.set(
        recipientStatsRef,
        {'unread_count': FieldValue.increment(1)},
        SetOptions(merge: true),
      );
    });
  }

  static clearUnread(String roomId) async {
    final myId = AuthService.me?.uid;
    if (myId == null) {
      throw Exception('User must be authenticated to clear unread messages');
    }
    final docRef =
        FirebaseFirestore.instance.collection('chatrooms').doc(roomId);
    final userStatsRef =
        FirebaseFirestore.instance.collection('realtime_data').doc(myId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      // We 'get' both so the transaction is aware of both states
      final snapshot = await transaction.get(docRef);
      final userSnapshot = await transaction.get(userStatsRef);

      if (!snapshot.exists) return;

      List<dynamic> usersInfo = List.from(snapshot.get('users_info'));
      int amountToSubtract = 0;

      for (var user in usersInfo) {
        if (user['id'] == myId) {
          amountToSubtract = user['unread_count'] ?? 0;
          user['unread_count'] = 0;
        }
      }

      transaction.update(docRef, {'users_info': usersInfo});

      if (amountToSubtract > 0) {
        if (userSnapshot.exists) {
          // If doc exists, decrement it
          transaction.update(userStatsRef,
              {'unread_count': FieldValue.increment(-amountToSubtract)});
        } else {
          // If doc doesn't exist but we had unreads in the room,
          // it means the global counter was out of sync.
          // We create it now at 0.
          transaction.set(userStatsRef, {'unread_count': 0});
        }
      }
    });
  }

  static updateReaction(
      String roomId, String messageId, Reaction reaction) async {
    await FirebaseFirestore.instance
        .collection('chatrooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({'reaction': reaction.toJson()});
  }
}
