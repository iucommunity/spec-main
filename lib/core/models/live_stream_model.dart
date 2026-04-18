import 'package:cloud_firestore/cloud_firestore.dart';

class LiveStreamModel {
  final String id;
  final String eventId;
  final String organizerId;
  final String status; // 'live', 'stopped', 'finished'
  final String? playbackId;
  final String? livePlaybackId;
  final List<String> allowedUsers;
  final Timestamp createdAt;
  final Timestamp? endedAt;

  LiveStreamModel({
    required this.id,
    required this.eventId,
    required this.organizerId,
    required this.status,
    this.playbackId,
    this.livePlaybackId,
    this.allowedUsers = const [],
    required this.createdAt,
    this.endedAt,
  });

  factory LiveStreamModel.fromJson(Map<String, dynamic> json, String id) =>
      LiveStreamModel(
        id: id,
        eventId: json['event_id'],
        organizerId: json['organizer_id'],
        status: json['status'] ?? 'live',
        playbackId: json['playback_id'],
        livePlaybackId: json['live_playback_id'],
        allowedUsers: List<String>.from(json['allowed_users'] ?? []),
        createdAt: json['created_at'],
        endedAt: json['ended_at'],
      );

  Map<String, dynamic> toMap() => {
        'event_id': eventId,
        'organizer_id': organizerId,
        'status': status,
        'playback_id': playbackId,
        'live_playback_id': livePlaybackId,
        'allowed_users': allowedUsers,
        'created_at': createdAt,
        'ended_at': endedAt,
      };
}
