import 'package:cached_network_image/cached_network_image.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:flutter/material.dart';

class VideoListItem extends StatelessWidget {
  final VideoModel video;
  const VideoListItem({super.key, required this.video});

  String? get _thumbUrl =>
      video.thumbUrl != null && video.thumbUrl!.isNotEmpty
          ? video.thumbUrl
          : null;

  @override
  Widget build(BuildContext context) {
    return Container(
        decoration: BoxDecoration(
            color: AppColors.glassFill,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.glassBorder)),
        padding: const EdgeInsets.all(16),
        child: Row(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.xs),
                  child: _thumbUrl != null
                      ? CachedNetworkImage(
                          imageUrl: _thumbUrl!,
                          width: 90,
                          height: 160,
                          memCacheHeight: 320,
                          memCacheWidth: 180,
                          fit: BoxFit.cover,
                          errorWidget: (context, url, error) =>
                              const Icon(Icons.error, color: AppColors.textSecondary),
                        )
                      : Container(
                          width: 90,
                          height: 160,
                          color: AppColors.surface)),
              Expanded(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                    Text(video.description,
                        softWrap: true,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          height: 1.25,
                          color: AppColors.textPrimary,
                        )),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          const Icon(IconlyLight.heart,
                              color: AppColors.textSecondary, size: 18),
                          Text(video.totalLikes.toString(),
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary)),
                          const SizedBox(width: 12),
                          const Icon(IconlyLight.chat,
                              color: AppColors.textSecondary, size: 18),
                          Text(video.totalComments.toString(),
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary))
                        ])
                  ])),
              Stack(alignment: Alignment.center, children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                      color: AppColors.primary, shape: BoxShape.circle),
                ),
                const Icon(
                  Icons.play_arrow,
                  size: 14,
                  color: Colors.white,
                )
              ])
            ]));
  }
}
