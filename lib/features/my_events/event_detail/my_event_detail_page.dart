import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:image_picker/image_picker.dart';
import 'package:omni_datetime_picker/omni_datetime_picker.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/helpers/reown_helper.dart';
import 'package:spectraven/core/services/firebase_service.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/event_task_widget.dart';
import 'package:spectraven/common/widgets/event_widget/venue_select_mode.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/qr_scanner.dart';
import 'package:spectraven/common/widgets/slide_widget.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/blockchain_service.dart';
import 'package:spectraven/core/services/event_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/event_budget_widget.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/event_guest_widget.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/ticket_sales_widget.dart';
import 'package:flutter/material.dart';
import 'package:reown_appkit/reown_appkit.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/venue_dropdown.dart';
import 'package:spectraven/features/video_feed/attached_videos.dart';

class MyEventDetailPage extends StatefulWidget {
  final String eventId;
  const MyEventDetailPage({required this.eventId, super.key});
  @override
  State<MyEventDetailPage> createState() => _MyEventDetailPageState();
}

class _MyEventDetailPageState extends State<MyEventDetailPage> {
  late Stream<DocumentSnapshot> stream;
  EventModel? _currentEvent;
  bool isEditable = false;

  @override
  void initState() {
    super.initState();
    stream = FirebaseFirestore.instance
        .collection('events')
        .doc(widget.eventId)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Event Detail',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        actions: [
          if (isEditable)
            IconButton(
              onPressed: () {
                if (_currentEvent != null) {
                  onDelete(_currentEvent!);
                } else {
                  AppHelper.showAlert(
                      context: context, content: 'Event not loaded yet');
                }
              },
              icon: const Icon(IconlyLight.delete, size: 24),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: StreamBuilder<DocumentSnapshot>(
          stream: stream,
          builder: (context, snapshot) {
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return const NoDataWidget();
            }

            EventModel event = EventModel.fromMap(
              snapshot.data!.data() as Map<String, dynamic>,
              widget.eventId,
            );
            _currentEvent = event;

            isEditable = event.userId == AuthService.me!.uid &&
                event.status == 'editable';
            WidgetsBinding.instance.addPostFrameCallback((d) {
              setState(() {});
            });

            return Column(children: [
              Expanded(
                  child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  spacing: 24,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Image slider ──
                    if (event.imageUrls.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        child: Stack(
                          children: [
                            SlideWidget(imageUrls: event.imageUrls),
                            if (isEditable)
                              Positioned(
                                right: 8,
                                top: 8,
                                child: IconButton(
                                  style: IconButton.styleFrom(
                                    backgroundColor:
                                        Colors.black.withValues(alpha: 0.4),
                                  ),
                                  onPressed: () => onEditImages(event),
                                  icon: const Icon(
                                    IconlyLight.edit,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                    // ── Title ──
                    RichText(
                        text: TextSpan(children: [
                      TextSpan(
                        text: event.name,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (isEditable)
                        WidgetSpan(
                            child: _buildEditButton(
                                onTap: () => onEditTitle(event))),
                    ])),

                    // ── Date/time & venue ──
                    Column(
                      spacing: 8,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(IconlyLight.calendar,
                                size: 20, color: AppColors.textSecondary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: RichText(
                                  text: TextSpan(children: [
                                TextSpan(
                                  text: formatDateTimeRange(
                                      event.start, event.end),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                if (isEditable)
                                  WidgetSpan(
                                      alignment: PlaceholderAlignment.middle,
                                      child: _buildEditButton(
                                          onTap: () => onEditDateTime(event))),
                              ])),
                            ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(IconlyLight.location,
                                size: 20, color: AppColors.textSecondary),
                            const SizedBox(width: 8),
                            Expanded(child: _buildVenue(event, isEditable)),
                          ],
                        ),
                      ],
                    ),

                    // ── Description ──
                    Column(
                        spacing: 8,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'About Event',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          RichText(
                              text: TextSpan(children: [
                            TextSpan(
                              text: event.description,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                            if (isEditable)
                              WidgetSpan(
                                  child: _buildEditButton(
                                      onTap: () => onEditDescription(event))),
                          ])),
                        ]),

                    // ── Attached Video ──
                    _buildAttachedVideoRow(event.id),

                    // ── Sections ──
                    if (event.status == 'editable')
                      EventTasksWidget(
                        event: event,
                        isEditable: isEditable,
                      ),
                    EventBudgetWidget(
                      event: event,
                      isEditable: isEditable,
                    ),
                    if (event.payType != 'Free')
                      event.visibility == "private"
                          ? EventGuestWidget(event: event)
                          : TicketSalesWidget(event: event),
                  ],
                ),
              )),
            ]);
          },
        ),
      ),
    );
  }

  Widget _buildAttachedVideoRow(String eventId) {
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('videos')
          .where('event_id', isEqualTo: eventId)
          .where(Filter.or(
            Filter('who_can_see', isEqualTo: 'everyone'),
            Filter('user.id', isEqualTo: AuthService.me!.uid),
            Filter('allowed_users', arrayContains: AuthService.me!.uid),
          ))
          .limit(1)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        final hasVideo =
            snapshot.hasData && snapshot.data!.docs.isNotEmpty;
        if (hasVideo) {
          return GestureDetector(
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => AttachedVideos(eventId: eventId),
              ));
            },
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 20,
                ),
                SizedBox(width: 8),
                Text(
                  'Attached Video',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          );
        } else {
          return const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.videocam_off_outlined,
                color: AppColors.textSecondary,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'No video attached',
                style: TextStyle(
                  fontSize: 17,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          );
        }
      },
    );
  }

  Widget _buildEditButton({required VoidCallback onTap}) {
    return GestureDetector(
        onTap: onTap,
        child: const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Icon(
              IconlyLight.edit,
              size: 20,
              color: AppColors.primary,
            )));
  }

  Widget _buildVenue(EventModel event, bool isEditable) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(children: [
          Text(
            event.venueTitle ?? "Venue Not Set",
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          if (isEditable && event.venueId == null)
            _buildEditButton(onTap: () => _showVenueSelection()),
        ]),
        if (event.fullAddress != null)
          Text(
            event.fullAddress!,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textMuted,
            ),
          ),
        if (isEditable && event.venueId != null)
          _buildEditButton(onTap: () => _showVenueSelection()),
      ],
    );
  }

  void _showVenueSelection() {
    AppHelper.showPopup(
      context,
      const VenueModeSelectionDialog(),
      onPop: (val) {
        if (val == 'custom') {
          AppHelper.showPopup(
            context,
            Builder(
              builder: (context) => VenueDropdown(
                nextEventPage: () {},
                setCustomVenue: _updateVenue,
              ),
            ),
          );
        } else if (val == 'marketplace') {
          context.push('/marketplace/venues');
        }
      },
    );
  }

  Future<void> _updateVenue(String venueId) async {
    AppHelper.setShowLoading(true);
    try {
      await EventService.updateVenue(true, widget.eventId, venueId);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      AppHelper.showAlert(context: context, content: 'Failed to update venue');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  // MARK: - Delete Event

  onDelete(EventModel event) async {
    var result = await AppHelper.showAlert(
        barrierDismissible: false,
        context: context,
        title: 'Cancel Event',
        content: 'Are you sure you want to cancel this event?',
        showCancelButton: true);
    if (result == "Cancel" || result == null) return;
    if (event.visibility == 'public' && event.payType != 'Free') {
      result = await AppHelper.showAlert(
          context: context,
          barrierDismissible: false,
          content:
              'This event is on-chain. Canceling requires wallet confirmation.');
      if (result == "Cancel") return;
    }
    if (event.visibility == 'private') {
      AppHelper.setShowLoading(true);
      try {
        await FirebaseFunctions.instance
            .httpsCallable('cancelPrivateEvent')
            .call({'eventId': event.id});
        Navigator.pop(context);
      } catch (e) {
        AppHelper.showAlert(
          context: context,
          content: 'Failed to delete event',
        );
      } finally {
        AppHelper.setShowLoading(false);
      }
    } else {
      AppHelper.setShowLoading(true);
      try {
        String? wallet_address = ReownHelper().getWalletAddress();
        if (wallet_address == null) {
          AppHelper.showAlert(context: context, content: 'Connect your wallet');
          return;
        }
        final result = await BlockchainService.generateTransactionParams(
            event.contractAddress!, wallet_address, 'cancel', {});
        AppHelper.setShowLoading(false);
        final sig = await ReownHelper().appKitModal.request(
            topic: ReownHelper().appKitModal.session!.topic ?? '',
            chainId: 'eip155:${result.data['domain']['chainId']}',
            request: SessionRequestParams(
                method: 'eth_signTypedData_v4',
                params: [wallet_address, jsonEncode(result.data)]));

        AppHelper.setShowLoading(true);
        final splitted1 = AppHelper().splitSignature(sig);
        await BlockchainService.relayTransaction(
            result.data['message']['functionSignature'],
            event.contractAddress!,
            wallet_address,
            splitted1);
        Navigator.pop(context);
      } on FirebaseFunctionsException catch (e) {
        AppHelper.showAlert(context: context, content: e.message);
      } catch (e) {
        if (e is ReownAppKitModalException) return;
        print(e);
        AppHelper.showAlert(context: context, content: 'Failed to cancel');
      } finally {
        AppHelper.setShowLoading(false);
      }
    }
  }

  void _showQrScanner(EventModel event) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      builder: (_) => QrScanner(eventId: event.id),
    );
  }

  // MARK: - Edit handlers

  void onEditTitle(EventModel event) {
    AppHelper.setShowLoading(true);
    try {
      final TextEditingController controller = TextEditingController();
      controller.text = event.name;
      AppHelper.showPopup(
        context,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Event Title",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            MyInput(
              controller: controller,
              autofocus: true,
              placeholder: "Enter title",
            ),
            const SizedBox(height: 20),
            Row(
              spacing: 16,
              children: [
                Expanded(
                    child: ActionButton(
                  onPressed: () =>
                      Navigator.of(context).pop(controller.text.trim()),
                  buttonText: "OK",
                )),
                Expanded(
                    child: ActionButton(
                  isActive: false,
                  buttonText: "Cancel",
                  onPressed: () {
                    context.pop();
                  },
                )),
              ],
            ),
          ],
        ),
        onPop: (value) {
          if (value != null) {
            FirebaseFirestore.instance
                .collection('events')
                .doc(event.id)
                .update({'name': value});
          }
        },
      );
    } catch (e) {
      AppHelper.showAlert(
          context: context, content: 'Failed to update event title');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  void onEditDescription(EventModel event) {
    AppHelper.setShowLoading(true);
    try {
      final TextEditingController controller = TextEditingController();
      controller.text = event.description;
      AppHelper.showPopup(
        context,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Event Description",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            MyInput(
              multiline: true,
              keyboardType: TextInputType.multiline,
              controller: controller,
              autofocus: true,
              placeholder: "Enter description",
            ),
            const SizedBox(height: 20),
            Row(
              spacing: 16,
              children: [
                Expanded(
                    child: ActionButton(
                  onPressed: () =>
                      Navigator.of(context).pop(controller.text.trim()),
                  buttonText: "OK",
                )),
                Expanded(
                    child: ActionButton(
                  isActive: false,
                  buttonText: "Cancel",
                  onPressed: () => Navigator.of(context).pop(),
                )),
              ],
            ),
          ],
        ),
        onPop: (value) {
          if (value != null) {
            FirebaseFirestore.instance
                .collection('events')
                .doc(event.id)
                .update({'description': value});
          }
        },
      );
    } catch (e) {
      AppHelper.showAlert(
          context: context, content: 'Failed to update event title');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  void onEditDateTime(EventModel event) async {
    // Step 1: Pick start date/time
    final pickedStart = await showOmniDateTimePicker(
      context: context,
      title: const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('Select Start Date & Time',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      firstDate: DateTime.now(),
      initialDate: event.start,
    );
    if (pickedStart == null || !mounted) return;

    // Step 2: Pick end date/time (only dates >= start are selectable)
    DateTime endInitial = event.end.isAfter(pickedStart)
        ? event.end
        : pickedStart.add(const Duration(minutes: 15));
    var pickedEnd = await showOmniDateTimePicker(
      context: context,
      title: const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('Select End Date & Time',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      firstDate: pickedStart,
      initialDate: endInitial,
    );
    if (pickedEnd == null || !mounted) return;

    // If same day and end time <= start time, bump to start + 15 min
    if (pickedEnd.year == pickedStart.year &&
        pickedEnd.month == pickedStart.month &&
        pickedEnd.day == pickedStart.day &&
        !pickedEnd.isAfter(pickedStart)) {
      pickedEnd = pickedStart.add(const Duration(minutes: 15));
    }

    final start = Timestamp.fromDate(pickedStart);
    final end = Timestamp.fromDate(pickedEnd);
    AppHelper.setShowLoading(true);
    try {
      if (event.visibility == 'private') {
        await EventService.updateEventDateTime(widget.eventId, start, end);
      } else {
        String? wallet_address = ReownHelper().getWalletAddress();
        if (wallet_address == null) {
          AppHelper.showAlert(
              context: context, content: 'Connect your walllet');
        }
        try {
          final result = await BlockchainService.generateTransactionParams(
              event!.contractAddress!, wallet_address!, 'updateTime', {
            'start': start.seconds * 1000,
            'end': end.seconds * 1000,
          });
          AppHelper.setShowLoading(false);
          final sig = await ReownHelper().appKitModal.request(
              topic: ReownHelper().appKitModal.session!.topic ?? '',
              chainId: 'eip155:${result.data['domain']['chainId']}',
              request: SessionRequestParams(
                  method: 'eth_signTypedData_v4',
                  params: [wallet_address, jsonEncode(result.data)]));

          AppHelper.setShowLoading(true);
          final splitted1 = AppHelper().splitSignature(sig);
          await BlockchainService.relayTransaction(
              result.data['message']['functionSignature'],
              event!.contractAddress!,
              wallet_address,
              splitted1);
          Navigator.pop(context);
          AppHelper.setShowLoading(false);
        } on FirebaseFunctionsException catch (e) {
          AppHelper.showAlert(context: context, content: e.message);
        } catch (e) {
          if (e is ReownAppKitModalException) return;
          AppHelper.showAlert(context: context, content: 'Failed to refund');
        }
      }
    } catch (e) {
      AppHelper.showAlert(
          context: context, content: 'Failed to update event title');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  void onEditVenue(EventModel event) {
    _showVenueSelection();
  }

  void onEditImages(EventModel event) async {
    AppHelper.setShowLoading(true);
    try {
      final images = (await ImagePicker().pickMultiImage()).take(4);
      if (images.isNotEmpty) {
        final urls = await FirebaseService.storeImagesAndGetUrl(
            images.map((file) => file.path).toList(), 'events/${event.id}');
        if (urls.isEmpty) {
          throw Exception('Failed to upload images');
        }
        await FirebaseFirestore.instance
            .collection('events')
            .doc(event.id)
            .update({'image_urls': urls});
      }
    } catch (e) {
      AppHelper.showAlert(context: context, content: 'Failed to update images');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }
}
