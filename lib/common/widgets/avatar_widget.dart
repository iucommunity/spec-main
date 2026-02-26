import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

class AvatarWidget extends StatelessWidget {
  const AvatarWidget(
      {super.key, required this.avatarUrl, this.name, this.radius = 24});
  final String? avatarUrl;
  final String? name;
  final double radius;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.glassBorderBlue,
          width: radius >= 20 ? 2 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0x304A7DFF),
            blurRadius: radius >= 20 ? 16 : 8,
            spreadRadius: 0,
          ),
        ],
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.secondary,
        backgroundImage: avatarUrl != null && avatarUrl!.isNotEmpty
            ? CachedNetworkImageProvider(avatarUrl!)
            : null,
        child: avatarUrl == null || avatarUrl!.isEmpty
            ? Text(
                (name != null && name!.isNotEmpty)
                    ? name![0].toUpperCase()
                    : '?',
                style: TextStyle(
                  fontSize: 16 * radius / 24,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              )
            : null,
      ),
    );
  }
}
