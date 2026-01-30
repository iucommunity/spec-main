import 'package:cached_network_image/cached_network_image.dart';
import 'package:iconly/iconly.dart';

import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:flutter/material.dart';

class VideoListItem extends StatelessWidget {
  final VideoModel video;
  const VideoListItem({super.key, required this.video});

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
        color: ColorConstants.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 5,
        child: Padding(
            padding: EdgeInsetsGeometry.all(16),
            child: Row(
                spacing: 12,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  video.thumbUrl != null
                      ? CachedNetworkImage(
                          imageUrl: video.thumbUrl!,
                          width: 90,
                          height: 160,
                          fit: BoxFit.contain,
                          errorWidget: (context, url, error) =>
                              Icon(Icons.error),
                        )
                      : Container(width: 90, height: 160, color: Colors.grey),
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
                            )),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Icon(IconlyLight.heart),
                              Text(video.totalLikes.toString(),
                                  style: TextStyles.labelSmall),
                              const SizedBox(width: 12),
                              Icon(IconlyLight.chat),
                              Text(video.totalComments.toString(),
                                  style: TextStyles.labelSmall)
                            ])
                      ])),
                  Stack(alignment: Alignment.center, children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                          color: ColorConstants.primaryBlue,
                          shape: BoxShape.circle),
                    ),
                    const Icon(
                      Icons.play_arrow,
                      size: 14,
                      color: Colors.white,
                    )
                  ])
                ])));
  }
}
