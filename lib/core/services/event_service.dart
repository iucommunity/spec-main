import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:spectraven/core/models/collaborator.dart';
import 'package:spectraven/core/models/contact_model.dart';
import 'package:spectraven/core/models/expense_model.dart';
import 'package:spectraven/core/models/task_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/models/event_model.dart';

class EventService {
  static createEvent(
      {required String eventId,
      required double budget,
      required String name,
      required String category,
      required String description,
      required List<String> urls,
      required DateTime start,
      required DateTime end,
      required List<Ticket> tickets,
      required int? maxTicketsPerUser,
      required int? minAttendancePercent,
      required String? payType,
      required String visibility,
      bool isOnline = false}) async {
    final data = {
      'event_id': eventId,
      'budget': budget,
      'name': name,
      'category': category,
      'description': description,
      'image_urls': urls,
      'start': Timestamp.fromDate(start).seconds,
      'end': Timestamp.fromDate(end).seconds,
      'visibility': visibility,
      'is_online': isOnline,
    };
    if (visibility == 'public') {
      if (payType != null) {
        data['pay_type'] = payType;
        if (payType != 'Free') {
          data['tickets'] = tickets.map((ticket) => ticket.toMap()).toList();
          // Only include max_tickets_per_user and min_attendance_percent if provided (offline events)
          if (maxTicketsPerUser != null) {
            data['max_tickets_per_user'] = maxTicketsPerUser;
          }
          if (minAttendancePercent != null) {
            data['min_attendance_percent'] = minAttendancePercent;
          }
        }
      }
    }
    await FirebaseFunctions.instance.httpsCallable('createEvent').call(data);
  }

  static updateVenue(bool isCustom, String eventId, String venueId) async {
    await FirebaseFunctions.instance
        .httpsCallable('updateVenueOfEvent')
        .call({'eventId': eventId, 'venueId': venueId, 'isCustom': isCustom});
  }

  static updateCatering(String eventId, String cateringId, int type) async {
    try {
      await FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .update({'catering_id': cateringId, 'catering_index': type});
      return true;
    } catch (error) {
      return false;
    }
  }

  static Future<bool> updateDecoration(
      String eventId, String decorationId, int packIndex) async {
    try {
      await FirebaseFirestore.instance.collection('events').doc(eventId).update(
          {'decoration_id': decorationId, 'decoration_pack_index': packIndex});
      return true;
    } catch (error) {
      return false;
    }
  }

  static addTask(String eventId, TaskModel task) async {
    await FirebaseFirestore.instance.collection('events').doc(eventId).update({
      'tasks': FieldValue.arrayUnion([task.toMap()])
    });
  }

  static addExpense(String eventId, ExpenseModel expense) async {
    await FirebaseFirestore.instance.collection('events').doc(eventId).update({
      'expenses': FieldValue.arrayUnion([expense.toMap()])
    });
  }

  static addCollaborator(String eventId, Collaborator collaborator) async {
    await FirebaseFirestore.instance.collection('events').doc(eventId).update({
      'collaborators': FieldValue.arrayUnion([collaborator.toMap()])
    });
  }

  static updateExpense(String eventId, List<ExpenseModel> expenses) async {
    await FirebaseFirestore.instance
        .collection('events')
        .doc(eventId)
        .update({'expenses': expenses.map((expense) => expense.toMap())});
  }

  static addGuest(String eventId, List<ContactModel> contacts) async {
    await FirebaseFunctions.instance.httpsCallable('inviteGuest').call({
      'eventId': eventId,
      'contacts': contacts.map((contact) => contact.toMap()).toList()
    });
  }

  static updateEventDateTime(
      String eventId, Timestamp start, Timestamp end) async {
    await FirebaseFunctions.instance
        .httpsCallable('updateDateTime')
        .call({'eventId': eventId, 'start': start.seconds, 'end': end.seconds});
  }

  static addReview(String eventId, String content, int rating) async {
    final uid = AuthService.me?.uid;
    if (uid == null) {
      throw Exception('User must be authenticated to add a review');
    }
    await FirebaseFirestore.instance
        .collection('events')
        .doc(eventId)
        .collection('reviews')
        .add({
      'event_id': eventId,
      'user_id': uid,
      'rating': rating,
      'content': content,
      'created_at': FieldValue.serverTimestamp()
    });
  }

  static refundTicket(String ticketId) async {
    await FirebaseFunctions.instance
        .httpsCallable('refundTicket')
        .call({'ticketId': ticketId});
  }
}
