import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';

class CustomNavBar extends StatefulWidget implements PreferredSizeWidget {
  @override
  final Size preferredSize;

  /// Title shown on the left side of the nav bar. Each main page passes its own.
  final String? title;

  CustomNavBar({super.key, this.title}) : preferredSize = const Size.fromHeight(56);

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
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              elevation: 0,
              automaticallyImplyLeading: false,
              titleSpacing: 20,
              title: widget.title == null
                  ? null
                  : Text(
                      widget.title!,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
              actionsPadding: const EdgeInsets.only(right: 12),
              actions: [
                _NavBarAction(
                  icon: IconlyLight.notification,
                  badgeCount: notificationCount,
                  onTap: () => context.push('/notifications'),
                ),
                const SizedBox(width: 10),
                _NavBarAction(
                  icon: IconlyLight.chat,
                  badgeCount: chatCount,
                  onTap: () => context.push('/chats'),
                ),
                const SizedBox(width: 10),
                _NavBarAction(
                  icon: IconlyLight.category,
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
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.glassFill,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.glassBorder,
                width: 1.2,
              ),
            ),
            child: Center(
              child: Icon(icon, size: 20, color: AppColors.textPrimary),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: badgeCount > 9 ? 5 : 0,
                ),
                constraints: const BoxConstraints(
                  minWidth: 18,
                  minHeight: 18,
                ),
                decoration: BoxDecoration(
                  color: AppColors.badge,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: AppColors.background,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
