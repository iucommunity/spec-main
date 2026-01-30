import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewModel {
  String id;
  String eventId;
  String userId;
  Timestamp createdAt;
  int rating;
  String content;
  ReviewModel(
      {this.id = "",
      required this.eventId,
      required this.userId,
      required this.createdAt,
      required this.rating,
      required this.content});

  Map<String, dynamic> toMap() {
    return {
      'event_id': eventId,
      'user_id': userId,
      'created_at': createdAt,
      'rating': rating,
      'content': content
    };
  }

  factory ReviewModel.fromMap(Map<String, dynamic> map, String id) {
    return ReviewModel(
        id: id,
        eventId: map['event_id'] ?? '',
        userId: map['user_id'] ?? '',
        createdAt: map['created_at'] ?? Timestamp.now(),
        rating: map['rating'] ?? 0, // This line might be causing the issue
        content: map['content'] ?? '');
  }
}
