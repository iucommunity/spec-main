import 'package:cloud_firestore/cloud_firestore.dart';

class VideoModel {
  final String id;
  final String description;
  final String eventId;
  final String videoStatus;

  final String? playbackId;
  final String? livePlaybackId;
  final String? assetId;
  final String? thumbUrl;

  final String whoCanSee;
  final bool allowComments;
  int? totalComments;
  int totalLikes;
  final double score;
  final Timestamp createdAt;
  final List<String> allowedUsers;
  final VideoUserModel user;
  final bool isLive;
  final String publishStatus;
  VideoModel(
      {required this.id,
      required this.description,
      required this.eventId,
      required this.playbackId,
      required this.videoStatus,
      required this.whoCanSee,
      required this.assetId,
      required this.allowComments,
      required this.createdAt,
      required this.allowedUsers,
      required this.user,
      required this.totalLikes,
      required this.score,
      this.livePlaybackId,
      this.totalComments,
      this.isLive = false,
      this.publishStatus = 'approved',
      required this.thumbUrl});

  factory VideoModel.fromJson(Map<String, dynamic> json, String id) =>
      VideoModel(
          id: id,
          description: json['description'],
          eventId: json['event_id'],
          playbackId: json['playback_id'],
          videoStatus: json['video_status'],
          whoCanSee: json['who_can_see'],
          assetId: json['asset_id'],
          allowComments: json['allow_comments'],
          createdAt: json['created_at'],
          allowedUsers: List<String>.from(json['allowed_users']),
          totalLikes: json['total_likes'] ?? 0,
          isLive: json['is_live'] ?? false,
          livePlaybackId: json['live_playback_id'],
          totalComments: json['total_comments'],
          score: double.parse((json['score'] ?? 0).toString()),
          thumbUrl: json['thumb_url'],
          publishStatus: json['publish_status'] ?? 'approved',
          user: VideoUserModel.fromJson(json['user']));
}

class VideoUserModel {
  final String id;
  final String firstName;
  final String lastName;
  final String avatarUrl;

  VideoUserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.avatarUrl,
  });
  factory VideoUserModel.fromJson(Map<String, dynamic> json) => VideoUserModel(
        id: json['id'],
        firstName: json['first_name'],
        lastName: json['last_name'],
        avatarUrl: json['avatar_url'],
      );
}
