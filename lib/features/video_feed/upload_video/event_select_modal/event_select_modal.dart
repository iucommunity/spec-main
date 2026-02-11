import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/PaginatedFirestoreListView.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/primary_cta_button.dart';
import 'package:spectraven/features/video_feed/upload_video/event_select_modal/event_select_item.dart';
import 'package:flutter/material.dart';

class EventSelectModal extends StatefulWidget {
  const EventSelectModal({super.key});

  @override
  _EventSelectModalState createState() => _EventSelectModalState();
}

class _EventSelectModalState extends State<EventSelectModal> {
  final query = FirebaseFirestore.instance
      .collection('events')
      .where('user_id', isEqualTo: AuthService.me!.uid)
      .orderBy('start', descending: true);
  EventModel? selected;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Stack(
        alignment: Alignment.centerRight,
        children: [
          SizedBox(
            width: double.infinity,
            child: Text(
              'Attach Event',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.close_rounded,
              size: 22,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.xxl),
      SizedBox(
          height: MediaQuery.of(context).size.height * 0.5,
          child: PaginatedFirestoreListView(
              query: query,
              fromJson: (json, id) => EventModel.fromMap(json, id),
              itemBuilder: (snapshot, index) {
                return GestureDetector(
                    onDoubleTap: () {
                      setState(() {
                        selected = null;
                      });
                    },
                    onTap: () {
                      setState(() {
                        selected = snapshot;
                      });
                    },
                    child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: EventSelectItem(
                            event: snapshot,
                            selected: snapshot.id == selected?.id)));
              })),
      const SizedBox(height: AppSpacing.xxl),
      SizedBox(
          width: double.infinity,
          child: PrimaryCTAButton(
              text: 'Attach',
              icon: Icons.link_rounded,
              onPressed: () {
                if (selected == null) {
                  AppHelper.showAlert(
                      context: context, content: 'Please select an event');
                  return;
                }
                Navigator.pop(context, selected);
              }))
    ]);
  }
}
