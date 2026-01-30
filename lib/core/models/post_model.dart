import 'package:cloud_firestore/cloud_firestore.dart';

class VideoPost {
  String id;
  String userId;
  String videoUrl;
  String description;
  String thumbnailUrl;
  Timestamp createdAt;
  VideoPost(
      {this.id = "",
      required this.userId,
      required this.thumbnailUrl,
      required this.videoUrl,
      required this.description,
      required this.createdAt});

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'thumbnail_url': thumbnailUrl,
      'video_url': videoUrl,
      'description': description,
      'created_at': createdAt
    };
  }

  factory VideoPost.fromMap(Map<String, dynamic> map, String id) {
    return VideoPost(
        id: id,
        userId: map['user_id'],
        thumbnailUrl: map['thumbnail_url'],
        videoUrl: map['video_url'],
        description: map['description'],
        createdAt: map['created_at'] ?? Timestamp.now());
  }
}
