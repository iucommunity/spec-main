import 'package:spectraven/common/components/loading_bar.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/cupertino.dart';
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
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text("Notifications"),
        backgroundColor: ColorConstants.backgroundColor,
      ),
      backgroundColor: ColorConstants.backgroundColor,
      child: SafeArea(
        child: FirestoreListView.separated(
          query: query,
          padding: const EdgeInsets.all(24),
          loadingBuilder: (context) => const LoadingOverlay(),
          errorBuilder: (context, obj, trace) => const NoDataWidget(
            text: "No Notifications",
          ),
          emptyBuilder: (context) =>
              const NoDataWidget(text: 'No Notifications'),
          itemBuilder: (context, snapshot) => _buildNotificationTile(snapshot),
          separatorBuilder: (context, index) => const SizedBox(height: 12),
        ),
      ),
    );
  }

  Widget _buildNotificationTile(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            if (!data['read'])
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: ColorConstants.primaryBlue,
                  shape: BoxShape.circle,
                ),
              ),
            Expanded(
                child: Text(
              data['message'],
              style: TextStyles.text,
            )),
            Timeago(
              builder: (context, value) => Text(
                value,
                style: TextStyles.textSmall.copyWith(
                  color: ColorConstants.primaryBlue,
                ),
              ),
              date: (data['created_at'] as Timestamp).toDate(),
            ),
          ],
        ),
      ),
    );
  }
}
