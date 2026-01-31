import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';

class CustomNavBar extends StatefulWidget
    implements ObstructingPreferredSizeWidget {
  @override
  final Size preferredSize;

  const CustomNavBar({super.key})
      : preferredSize =
            const Size.fromHeight(kMinInteractiveDimensionCupertino);

  @override
  bool shouldFullyObstruct(BuildContext context) => true;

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

        return AppBar(
          backgroundColor: ColorConstants.backgroundColor,
          actionsPadding: EdgeInsets.only(right: 16),
          actions: [
            GestureDetector(
              onTap: () {
                context.push('/notifications');
              },
              child: notificationCount > 0
                  ? Badge.count(
                      count: notificationCount,
                      child: const Icon(
                        CupertinoIcons.bell,
                        size: 24,
                      ),
                    )
                  : const Icon(
                      CupertinoIcons.bell,
                      size: 24,
                    ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                context.push('/chats');
              },
              child: chatCount > 0
                  ? Badge.count(
                      count: chatCount,
                      child: const Icon(
                        CupertinoIcons.chat_bubble_2,
                        size: 24,
                      ),
                    )
                  : const Icon(
                      CupertinoIcons.chat_bubble_2,
                      size: 24,
                    ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                context.push('/menu');
              },
              child: const Icon(
                CupertinoIcons.bars,
                size: 24,
              ),
            ),
          ],
        );
      },
    );
  }
}
