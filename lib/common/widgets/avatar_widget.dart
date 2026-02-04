import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class AvatarWidget extends StatelessWidget {
  const AvatarWidget(
      {super.key, required this.avatarUrl, this.name, this.radius = 24});
  final String? avatarUrl;
  final String? name;
  final double radius;
  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: ColorConstants.primaryBlue,
      backgroundImage: avatarUrl != null && avatarUrl!.isNotEmpty
          ? CachedNetworkImageProvider(avatarUrl!)
          : null,
      child: avatarUrl == null || avatarUrl!.isEmpty
          ? Text(
              (name != null && name!.isNotEmpty) ? name![0].toUpperCase() : '?',
              style: TextStyles.h4.copyWith(
                fontSize: TextStyles.h4.fontSize! * radius / 24,
                color: ColorConstants.white,
              ),
            )
          : null,
    );
  }
}
