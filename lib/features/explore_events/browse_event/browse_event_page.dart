import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/slide_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/models/user_model.dart';
import 'package:flutter/cupertino.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/features/explore_events/browse_event/widgets/purchase_dialog.dart';

class BrowseEventPage extends StatefulWidget {
  final String eventId;
  const BrowseEventPage({required this.eventId, super.key});

  @override
  State<BrowseEventPage> createState() => _BrowseEventPageState();
}

class _BrowseEventPageState extends State<BrowseEventPage> {
  late Future<DocumentSnapshot> _eventFuture;

  @override
  void initState() {
    super.initState();
    _eventFuture = FirebaseFirestore.instance
        .collection('events')
        .doc(widget.eventId)
        .get();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text("Event Details"),
      ),
      child: SafeArea(
        child: FutureBuilder<DocumentSnapshot>(
          future: _eventFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingOverlay();
            }

            if (!snapshot.hasData ||
                !snapshot.data!.exists ||
                snapshot.hasError) {
              return const NoDataWidget(text: 'Event not found');
            }

            final eventData = snapshot.data!.data() as Map<String, dynamic>;
            final event = EventModel.fromMap(eventData, widget.eventId);
            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      spacing: 24,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Image slide
                        if (event.imageUrls.isNotEmpty)
                          SlideWidget(imageUrls: event.imageUrls),
                        // Title
                        Text(
                          event.name,
                          style: TextStyles.h2.copyWith(
                            color: ColorConstants.typo,
                          ),
                        ),
                        // Date/time and venue block
                        Column(
                          spacing: 8,
                          children: [
                            // Date/time row
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  IconlyLight.calendar,
                                  size: 20,
                                  color: ColorConstants.neutral2,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    formatDateTimeRange(event.start, event.end),
                                    style: TextStyles.s14w400.copyWith(
                                      color: ColorConstants.neutral2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            // Venue row
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  IconlyLight.location,
                                  size: 20,
                                  color: ColorConstants.neutral2,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        event.venueTitle ?? "Venue Not Set",
                                        style: TextStyles.s14w400.copyWith(
                                          color: ColorConstants.neutral2,
                                        ),
                                      ),
                                      if (event.fullAddress != null)
                                        Text(
                                          event.fullAddress!,
                                          style: TextStyles.s14w400.copyWith(
                                            color: ColorConstants.neutral3,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        // Organizer info
                        FutureBuilder<DocumentSnapshot>(
                          future: FirebaseFirestore.instance
                              .collection('users')
                              .doc(event.userId)
                              .get(),
                          builder: (context, userSnapshot) {
                            if (!userSnapshot.hasData) {
                              return const SizedBox.shrink();
                            }
                            final userData = userSnapshot.data!.data()
                                as Map<String, dynamic>;
                            final user = UserModel.fromJson(
                              userData,
                              userSnapshot.data!.id,
                            );
                            return GestureDetector(
                              onTap: () {
                                context.push('/browse_profile/${event.userId}');
                              },
                              behavior: HitTestBehavior.translucent,
                              child: Row(
                                spacing: 16,
                                children: [
                                  AvatarWidget(
                                      avatarUrl: user.avatarUrl,
                                      name: user.firstName,
                                      radius: 24),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: 4,
                                    children: [
                                      Text(
                                        '${user.firstName} ${user.lastName}',
                                        style: TextStyles.textBold,
                                      ),
                                      Text(
                                        'Organizer',
                                        style: TextStyles.textSmall.copyWith(
                                          color: ColorConstants.hint,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        // Description
                        Column(
                          spacing: 8,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "About Event",
                              style: TextStyles.h4,
                            ),
                            Text(
                              event.description,
                              style: TextStyles.text.copyWith(
                                color: ColorConstants.typo,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // Purchase Tickets button
                if (event.status == 'editable' && event.payType != 'Free')
                  _buildBottomAction(event),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBottomAction(EventModel event) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: MyButton(
              buttonText: "Purchase Tickets",
              onPressed: () {
                _showTicketModal(event);
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showTicketModal(EventModel event) {
    AppHelper.showPopup(context, TicketPurchaseModal(event: event),
        onPop: (val) {});
  }
}
