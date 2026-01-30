import 'package:cloud_firestore/cloud_firestore.dart';

class CommentModel {
  String comment;
  CommentUser user;
  Timestamp createdAt;
  CommentModel(
      {required this.comment, required this.user, required this.createdAt});
  factory CommentModel.fromMap(Map map) {
    return CommentModel(
        comment: map['comment'],
        user: CommentUser.fromMap(map['user']),
        createdAt: map['created_at']);
  }
}

class CommentUser {
  final String id;
  final String firstName;
  final String lastName;
  final String avatarUrl;
  CommentUser(
      {required this.id,
      required this.firstName,
      required this.lastName,
      required this.avatarUrl});
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'first_name': firstName,
      'last_name': lastName,
      'avatar_url': avatarUrl
    };
  }

  factory CommentUser.fromMap(Map map) {
    return CommentUser(
        id: map['id'],
        firstName: map['first_name'],
        lastName: map['last_name'],
        avatarUrl: map['avatar_url']);
  }
}
