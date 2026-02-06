import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';

class CustomNavBar extends StatefulWidget implements PreferredSizeWidget {
  @override
  final Size preferredSize;

  CustomNavBar({super.key})
      : preferredSize = const Size.fromHeight(56);

  @override
  State<CustomNavBar> createState() => _CustomNavBarState();
}

class _CustomNavBarState extends State<CustomNavBar> {
  Stream<DocumentSnapshot<Map<String, dynamic>>> listener = FirebaseFirestore
      .instance
      .collection('realtime_data')
      .doc(AuthService.me!.uid)
      .snapshots();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: listener,
      builder: (context, snapshot) {
        int notificationCount = 0;
        int chatCount = 0;

        if (snapshot.hasData && snapshot.data!.data() != null) {
          final data = snapshot.data!.data()!;
          notificationCount = data['notification_count'] ?? 0;
          chatCount = data['unread_count'] ?? 0;
          AppHelper.unreadCount.value = chatCount;
          AppHelper.notificationCount.value = notificationCount;
        }

        return ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: AppEffects.activeBlurSigma * 0.5,
              sigmaY: AppEffects.activeBlurSigma * 0.5,
            ),
            child: AppBar(
              backgroundColor: AppColors.background.withValues(alpha: 0.8),
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              elevation: 0,
              actionsPadding: const EdgeInsets.only(right: 16),
              actions: [
                _NavBarAction(
                  icon: CupertinoIcons.bell,
                  badgeCount: notificationCount,
                  onTap: () => context.push('/notifications'),
                ),
                const SizedBox(width: 8),
                _NavBarAction(
                  icon: CupertinoIcons.chat_bubble_2,
                  badgeCount: chatCount,
                  onTap: () => context.push('/chats'),
                ),
                const SizedBox(width: 8),
                _NavBarAction(
                  icon: CupertinoIcons.bars,
                  onTap: () => context.push('/menu'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NavBarAction extends StatelessWidget {
  final IconData icon;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavBarAction({
    required this.icon,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: badgeCount > 0
              ? Badge.count(
                  count: badgeCount,
                  backgroundColor: AppColors.badge,
                  child: Icon(icon, size: 24, color: AppColors.textPrimary),
                )
              : Icon(icon, size: 24, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
