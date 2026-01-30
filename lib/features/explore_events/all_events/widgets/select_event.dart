import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/components/gradient_button.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:flutter/material.dart';

class SelectEvent extends StatefulWidget {
  final bool isPrivateEvent;
  const SelectEvent({super.key, this.isPrivateEvent = false});
  @override
  _SelectEventState createState() => _SelectEventState();
}

class _SelectEventState extends State<SelectEvent> {
  List<EventModel> events = [];
  String? selected;
  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((duration) {
      if (widget.isPrivateEvent) {
        FirebaseFirestore.instance
            .collection('events')
            .where('user_id', isEqualTo: AuthService.me!.uid)
            .where('visibility', isEqualTo: "private")
            .where('status', isEqualTo: 'editable')
            .orderBy('start')
            .get()
            .then((snapshot) {
          if (mounted) {
            setState(() {
              events = snapshot.docs.map((event) {
                return EventModel.fromMap(event.data(), event.id);
              }).toList();
            });
          }
        }, onError: (err) {});
      } else {
        FirebaseFirestore.instance
            .collection('events')
            .where('user_id', isEqualTo: AuthService.me!.uid)
            .where('status', isEqualTo: 'editable')
            .orderBy('start')
            .get()
            .then((snapshot) {
          if (mounted) {
            setState(() {
              events = snapshot.docs.map((event) {
                return EventModel.fromMap(event.data(), event.id);
              }).toList();
            });
          }
        }, onError: (err) {});
      }
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        side: BorderSide.none,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flex(
            direction: Axis.horizontal,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(width: 24, height: 24),
              const Expanded(
                  child: Text(
                "Select Event",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
              )),
              IconButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(
                  Icons.close,
                  size: 24,
                  color: Color(0xFF9BA2A6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          CustomDropdown(
            value: selected,
            label: 'EVENT',
            onSelected: (eventId) {
              setState(() {
                selected = eventId;
              });
            },
            placeholder: events.isEmpty ? 'No Events' : 'Select Event',
            options: events.map((event) {
              return MapEntry(event.name, event.id);
            }).toList(),
          ),
          const SizedBox(height: 30),
          MyButton(
              buttonText: 'Select',
              onPressed: () async {
                if (selected == null) {
                  AppHelper.showAlert(
                      context: context, content: 'Please select an event');
                } else {
                  Navigator.pop(context, selected);
                }
              }),
        ],
      ),
    );
  }
}
