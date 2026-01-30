import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/guest_model.dart';
import 'package:spectraven/core/services/event_service.dart';
import 'package:spectraven/features/video_feed/upload_video/contact_select.dart';
import 'package:spectraven/features/my_events/invitations/widget/custom_badge.dart';
import 'package:spectraven/features/my_events/invitations/widget/guest_card.dart';

class ViewGuestsPage extends StatefulWidget {
  final String eventId;
  const ViewGuestsPage({required this.eventId, super.key});

  @override
  _ViewGuestsPageState createState() => _ViewGuestsPageState();
}

class _ViewGuestsPageState extends State<ViewGuestsPage> {
  String currentFilter = "All";
  late Stream<QuerySnapshot> stream;
  String filter = "";

  @override
  void initState() {
    super.initState();
    stream = FirebaseFirestore.instance
        .collection('events')
        .doc(widget.eventId)
        .collection('invitations')
        .orderBy('created_at')
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(middle: Text("Invitations")),
        child: SafeArea(
            child: Padding(
                padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
                child: Column(children: [
                  Expanded(
                      child: StreamBuilder(
                          stream: stream,
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return Container();
                            }
                            return Column(children: [
                              Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                        snapshot.data!.docs
                                            .where((obj) {
                                              return (obj.data() as Map<String,
                                                          dynamic>)[
                                                      'attending_status'] !=
                                                  "Pending";
                                            })
                                            .length
                                            .toString(),
                                        style: TextStyles.h3.copyWith(
                                            color: ColorConstants.primaryBlue)),
                                    const SizedBox(width: 4),
                                    Text("Attending",
                                        style: TextStyles.text.copyWith(
                                            color: ColorConstants.neutral2)),
                                    const SizedBox(width: 12),
                                    Text(snapshot.data!.docs.length.toString(),
                                        style: TextStyles.h3),
                                    const SizedBox(width: 4),
                                    Text("Invited",
                                        style: TextStyles.text.copyWith(
                                            color: ColorConstants.neutral2)),
                                    const Spacer(),
                                    if (true) //widget.editable)
                                      GestureDetector(
                                          onTap: () {
                                            AppHelper.showPopup(
                                                context, const ContactSelect(),
                                                onPop: (contacts) async {
                                              if (contacts == null) return;
                                              AppHelper.setShowLoading(true);
                                              try {
                                                await EventService.addGuest(
                                                    widget.eventId, contacts);
                                              } catch (e) {
                                                AppHelper.showAlert(
                                                    context: context,
                                                    content: 'Failed to send invite');
                                              } finally {
                                                AppHelper.setShowLoading(false);
                                              }
                                            });
                                          },
                                          child: const Text("Send Invite",
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  height: 1.25,
                                                  color: ColorConstants
                                                      .primaryBlue,
                                                  decoration:
                                                      TextDecoration.underline,
                                                  decorationColor:
                                                      ColorConstants
                                                          .primaryBlue)))
                                  ]),
                              const SizedBox(height: 24),
                              Row(
                                  children: [
                                'All',
                                'Attending',
                                'Not Attending',
                                'Pending'
                              ]
                                      .map((value) => Row(children: [
                                            GestureDetector(
                                                onTap: () {
                                                  setState(() {
                                                    currentFilter = value;
                                                  });
                                                },
                                                child: CustomBadge(
                                                    isActive:
                                                        currentFilter == value,
                                                    label: value,
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 12,
                                                        vertical: 8),
                                                    radius: 8)),
                                            const SizedBox(width: 4)
                                          ]))
                                      .toList()),
                              const SizedBox(height: 16),
                              Expanded(
                                  child: ListView(
                                      padding: EdgeInsets.zero,
                                      children:
                                          snapshot.data!.docs.where((obj) {
                                        return (obj.data() as Map)[
                                                    'attending_status'] ==
                                                currentFilter ||
                                            currentFilter == 'All';
                                      }).map((guest) {
                                        return Column(children: [
                                          GuestCard(
                                              guest: InvitationModel.fromMap(
                                                  guest.data()
                                                      as Map<String, dynamic>,
                                                  guest.id)),
                                          const SizedBox(height: 8),
                                        ]);
                                      }).toList()))
                            ]);
                          }))
                ]))));
  }
}
