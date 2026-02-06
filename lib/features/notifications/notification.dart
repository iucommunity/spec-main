import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:timeago_flutter/timeago_flutter.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({Key? key}) : super(key: key);

  @override
  _NotificationsPageState createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  Query query = FirebaseFirestore.instance
      .collection('users')
      .doc(AuthService.me!.uid)
      .collection('notifications')
      .orderBy('created_at', descending: true);
  @override
  void dispose() {
    _markAllNotificationsRead();
    super.dispose();
  }

  Future<void> _markAllNotificationsRead() async {
    final snapshot = await query.where('read', isEqualTo: false).get();
    final batch = FirebaseFirestore.instance.batch();

    for (var doc in snapshot.docs) {
      batch.update(doc.reference, {'read': true});
    }
    batch.update(
        FirebaseFirestore.instance
            .collection("realtime_data")
            .doc(AuthService.me!.uid),
        {'notification_count': FieldValue.increment(-snapshot.docs.length)});
    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Notifications',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: FirestoreListView.separated(
        query: query,
        padding: const EdgeInsets.all(20),
        loadingBuilder: (context) => const LoadingOverlay(),
        errorBuilder: (context, obj, trace) => const NoDataWidget(
          text: 'No Notifications',
        ),
        emptyBuilder: (context) =>
            const NoDataWidget(text: 'No Notifications'),
        itemBuilder: (context, snapshot) => _buildNotificationTile(snapshot),
        separatorBuilder: (context, index) => const SizedBox(height: 10),
      ),
    );
  }

  Widget _buildNotificationTile(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final bool isUnread = data['read'] == false;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isUnread ? AppColors.glassFillLight : AppColors.glassFill,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(
          color: isUnread ? AppColors.glassBorderBlue : AppColors.glassBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isUnread) ...[
            Container(
              margin: const EdgeInsets.only(top: 6),
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              data['message'],
              style: TextStyle(
                fontSize: 14,
                fontWeight: isUnread ? FontWeight.w500 : FontWeight.w400,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Timeago(
            builder: (context, value) => Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
            date: (data['created_at'] as Timestamp).toDate(),
          ),
        ],
      ),
    );
  }
}
