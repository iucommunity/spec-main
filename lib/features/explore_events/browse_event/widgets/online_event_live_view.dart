import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';

class OnlineEventLiveView extends StatelessWidget {
  final String eventId;
  const OnlineEventLiveView({required this.eventId, super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: const GlassAppBar(title: "Live Event"),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('videos')
            .where('event_id', isEqualTo: eventId)
            .where('video_status', isEqualTo: 'live_active')
            .limit(1)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingOverlay();
          }

          if (!snapshot.hasData ||
              snapshot.data!.docs.isEmpty ||
              snapshot.hasError) {
            return Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.videocam_off_rounded,
                      size: 48,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Event hasn't started yet",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Check back when the organizer goes live",
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    const SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final videoDoc = snapshot.data!.docs.first;
          final videoData = videoDoc.data() as Map<String, dynamic>;
          final video = VideoModel.fromJson(videoData, videoDoc.id);

          return VideoItemPage(
            video: video,
            play: true,
            showLive: true,
          );
        },
      ),
    );
  }
}
