import 'package:cloud_firestore/cloud_firestore.dart';

class InvitationModel {
  String id;
  String firstName;
  String lastName;
  String avatarUrl;
  String attendingStatus;
  Timestamp createdAt;
  InvitationModel(
      {this.id = "",
      required this.firstName,
      required this.lastName,
      this.avatarUrl = "",
      required this.createdAt,
      this.attendingStatus = "Pending"});
  Map<String, dynamic> toMap() {
    return {
      'first_name': firstName,
      'last_name': lastName,
      'attending_status': attendingStatus,
    };
  }

  factory InvitationModel.fromMap(Map<String, dynamic> map, String id) {
    return InvitationModel(
        id: id,
        firstName: map['first_name'],
        lastName: map['last_name'],
        avatarUrl: map['avatar_url'] ?? '',
        attendingStatus: map['attending_status'],
        createdAt: map['created_at']);
  }
}
