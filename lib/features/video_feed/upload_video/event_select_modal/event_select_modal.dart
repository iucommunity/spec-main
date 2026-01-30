import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/gradient_button.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/PaginatedFirestoreListView.dart';
import 'package:spectraven/common/widgets/searchbar_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/models/event_model.dart';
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
      Flex(
        direction: Axis.horizontal,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox(
            width: 24,
            height: 24,
          ),
          const Text(
            'Attach Event',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
          ),
          IconButton(
            onPressed: () {
              Navigator.pop(context);
            },
            icon: const Icon(
              Icons.close,
              size: 24,
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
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
                    child: EventSelectItem(
                        event: snapshot,
                        selected: snapshot.id == selected?.id));
              })),
      const SizedBox(height: 24),
      SizedBox(
          width: double.infinity,
          child: MyButton(
              buttonText: "Attach",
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
