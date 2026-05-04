import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:dotted_line/dotted_line.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/helpers/reown_helper.dart';

import 'package:go_router/go_router.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/blockchain_service.dart';
import 'package:spectraven/core/services/connectivity_service.dart';
import 'package:spectraven/core/services/event_service.dart';
import 'package:spectraven/features/tickets/process_tip.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:reown_appkit/reown_appkit.dart';

class ExploreTicketQR extends StatefulWidget {
  final String ticketId;
  final bool showTip;
  const ExploreTicketQR(
      {super.key, required this.ticketId, this.showTip = false});
  @override
  _ExploreTicketQRState createState() => _ExploreTicketQRState();
}

class _ExploreTicketQRState extends State<ExploreTicketQR> {
  late Future<DocumentSnapshot> ticketDoc;
  Map<String, dynamic> ticketData = {};
  late Timer timer;
  String qrData = "";
  String? _ticketDescription;

  getTicketQR() async {
    final result = await FirebaseFunctions.instance
        .httpsCallable('getTicketQR')
        .call(widget.ticketId);
    if (!mounted) return;
    setState(() {
      qrData = result.data;
    });
  }

  Future<void> _fetchTicketDescription() async {
    final eventId = ticketData['event']?['id'] as String?;
    final ticketIdStr = ticketData['ticket_id'] as String?;
    if (eventId == null || ticketIdStr == null) return;
    final ticketIndex = int.tryParse(ticketIdStr);
    if (ticketIndex == null) return;
    final eventDoc = await FirebaseFirestore.instance
        .collection('events')
        .doc(eventId)
        .get();
    if (!eventDoc.exists || !mounted) return;
    final tickets = eventDoc.data()?['tickets'] as List<dynamic>?;
    if (tickets == null || ticketIndex >= tickets.length) return;
    final desc = (tickets[ticketIndex] as Map<String, dynamic>)['description'] as String?;
    if (desc != null && desc.isNotEmpty) {
      setState(() => _ticketDescription = desc);
    }
  }

  bool _isUsedOrPast = false;

  @override
  void initState() {
    final uid = AuthService.me?.uid;
    if (uid == null) {
      throw Exception('User not authenticated');
    }
    ticketDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tickets')
        .doc(widget.ticketId)
        .get()
        .then((doc) {
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final used = data['used'] == true;
        final eventEnd = data['event']?['end'] as Timestamp?;
        final eventStatus = data['event']?['status'] as String?;
        // Treat the event as "past" not just when its end time has passed
        // but also when it was cancelled, finished, or is in payout_pending —
        // those are all terminal states for ticket usage. Without this, a
        // cancelled event would still try to show the QR.
        final isPast = (eventEnd != null &&
                eventEnd.toDate().isBefore(DateTime.now())) ||
            eventStatus == 'cancelled' ||
            eventStatus == 'finished' ||
            eventStatus == 'payout_pending';
        if (used || isPast) {
          setState(() => _isUsedOrPast = true);
          timer.cancel();
          return doc;
        }
      }
      getTicketQR();
      return doc;
    });
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 30), (t) {
      if (!_isUsedOrPast) getTicketQR();
    });
    if (widget.showTip) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppHelper.showPopup(context, TipModal());
      });
    }
  }

  @override
  void dispose() {
    super.dispose();
    timer.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: AppBar(
          title: const Text("Your Ticket",
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
          actions: [
            if (ticketData.isNotEmpty && !_isUsedOrPast)
              IconButton(
                onPressed: onRefund,
                icon: const Icon(IconlyLight.arrow_left_circle,
                    color: AppColors.icon),
              ),
          ],
        ),
        body: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: FutureBuilder(
                future: ticketDoc,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.primary));
                  }
                  if (!snapshot.data!.exists) {
                    return Container();
                  }
                  ticketData =
                      snapshot.data!.data() as Map<String, dynamic>;
                  if (_ticketDescription == null) {
                    _fetchTicketDescription();
                  }
                  final eventData = ticketData['event'] as Map<String, dynamic>? ?? {};
                  final eventId = eventData['id'] as String?;
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          constraints: const BoxConstraints(maxWidth: 340),
                          decoration: BoxDecoration(
                            gradient: AppGradients.primary,
                            borderRadius: BorderRadius.circular(AppRadii.lg),
                            boxShadow: AppEffects.glowShadow,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // QR Section or Used indicator or Online Event
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(32, 20, 32, 16),
                                // Once the event has ended OR been cancelled,
                                // those terminal states should outrank "Used"
                                // — a verified ticket from a cancelled event
                                // is past, not still-active. The Builder
                                // wrapping the true-branch picks the right
                                // icon + label by priority.
                                child: _isUsedOrPast
                                    ? Builder(builder: (context) {
                                        final eventStatus =
                                            (ticketData['event'] as Map<
                                                    String,
                                                    dynamic>?)?['status']
                                                as String?;
                                        final eventEnd = (ticketData['event']
                                                as Map<String, dynamic>?)?[
                                            'end'] as Timestamp?;
                                        final isCancelled =
                                            eventStatus == 'cancelled';
                                        final isEnded = eventStatus ==
                                                'finished' ||
                                            eventStatus == 'payout_pending' ||
                                            (eventEnd != null &&
                                                eventEnd
                                                    .toDate()
                                                    .isBefore(DateTime.now()));
                                        final used =
                                            ticketData['used'] == true;

                                        // Priority: Cancelled > Past > Used.
                                        final IconData icon;
                                        final Color iconColor;
                                        final String title;
                                        final String subtitle;
                                        if (isCancelled) {
                                          icon = Icons.event_busy_rounded;
                                          iconColor = AppColors.error;
                                          title = 'Event Cancelled';
                                          subtitle =
                                              'This event was cancelled';
                                        } else if (isEnded) {
                                          icon = Icons.event_busy_rounded;
                                          iconColor = AppColors.error;
                                          title = 'Past';
                                          subtitle = 'This event has ended';
                                        } else if (used) {
                                          icon = Icons.check_circle_rounded;
                                          iconColor = AppColors.primary;
                                          title = 'Ticket Used';
                                          subtitle =
                                              'This ticket has already been scanned';
                                        } else {
                                          icon = Icons.event_busy_rounded;
                                          iconColor = AppColors.error;
                                          title = 'Past';
                                          subtitle =
                                              'This event is no longer active';
                                        }

                                        return Container(
                                          padding: const EdgeInsets.all(24),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(
                                                    AppRadii.sm),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(icon,
                                                  size: 80, color: iconColor),
                                              const SizedBox(height: 12),
                                              Text(
                                                title,
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w700,
                                                  color: iconColor,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                subtitle,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      })
                                    : qrData.isEmpty
                                        ? const SizedBox(
                                            height: 200,
                                            child: LoadingOverlay())
                                        : Container(
                                            padding:
                                                const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      AppRadii.sm),
                                            ),
                                            child:
                                                QrImageView(data: qrData),
                                          ),
                              ),
                              // Dotted line with cutouts
                              const DottedLine(
                                direction: Axis.horizontal,
                                lineLength: double.infinity,
                                lineThickness: 1.0,
                                dashLength: 6.0,
                                dashColor: Colors.white30,
                                dashGapLength: 4.0,
                              ),
                              // Info Section
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(32, 24, 32, 32),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      eventData['name'] as String? ?? 'Event',
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    Row(
                                      children: [
                                        _buildInfoColumn(
                                            'Date',
                                            eventData['start'] != null
                                                ? DateFormat('MMM dd, y').format(
                                                    (eventData['start'] as Timestamp).toDate())
                                                : '-'),
                                        const SizedBox(width: 20),
                                        _buildInfoColumn(
                                            'Time',
                                            eventData['start'] != null
                                                ? DateFormat('hh:mm a').format(
                                                    (eventData['start'] as Timestamp).toDate())
                                                : '-'),
                                        const SizedBox(width: 20),
                                        _buildInfoColumn(
                                            'Price',
                                            ticketData['is_fiat'] == true
                                                ? NumberFormat
                                                        .compactSimpleCurrency(
                                                    name: 'USD',
                                                  ).format(
                                                    ticketData['price'])
                                                : '${ticketData['price']}USDC'),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    _buildInfoColumn(
                                        'Location',
                                        eventData['venue_title'] ??
                                            'Not Set'),
                                    const SizedBox(height: 16),
                                    _buildInfoColumn('Number of people',
                                        ticketData['quantity'].toString()),
                                    if (_ticketDescription != null) ...[
                                      const SizedBox(height: 16),
                                      _buildInfoColumn(
                                          'Description', _ticketDescription!),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Cutout circles
                        Positioned(
                          top: 218,
                          left: -12,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: const BoxDecoration(
                              color: AppColors.background,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 218,
                          right: -12,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: const BoxDecoration(
                              color: AppColors.background,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (eventId != null) ...[
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: () => context.push('/explore_events/$eventId'),
                        child: Container(
                          width: 340,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            gradient: AppGradients.primary,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            boxShadow: AppEffects.glowShadow,
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(IconlyLight.show, color: Colors.white, size: 20),
                              SizedBox(width: 10),
                              Text(
                                'View Event',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                      ],
                    ),
                  );
                })));
  }

  Widget _buildInfoColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.6),
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  onRefund() async {
    if (!ConnectivityService.checkAndAlert(context)) return;
    AppHelper.showAlert(
        context: context,
        content: 'Are you sure you want a refund?',
        showCancelButton: true,
        onOkPressed: () async {
          if (ticketData['is_fiat']) {
            AppHelper.setShowLoading(true);
            try {
              await EventService.refundTicket(widget.ticketId);
              Navigator.pop(context);
            } catch (e) {
              AppHelper.showAlert(
                  context: context, content: "Failed to refund");
            }
            AppHelper.setShowLoading(false);
            return;
          }
          String? wallet_address = ReownHelper().getWalletAddress();
          if (wallet_address == null) {
            AppHelper.showAlert(
                context: context, content: 'Connect your walllet');
          }
          AppHelper.setShowLoading(true);
          try {
            final result = await BlockchainService.generateTransactionParams(
                ticketData['contract_address'], wallet_address!, 'refund', {
              'quantity': ticketData['quantity'],
              'ticketId': ticketData['ticket_id'],
              'docId': widget.ticketId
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
                ticketData['contract_address'],
                wallet_address,
                splitted1);

            final uid = AuthService.me?.uid;
            if (uid == null) {
              throw Exception('User not authenticated');
            }
            FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .collection('tickets')
                .doc(widget.ticketId)
                .snapshots()
                .firstWhere((doc) => doc.exists)
                .timeout(const Duration(seconds: 15));
            AppHelper.setShowLoading(false);
            Navigator.pop(context);
          } on FirebaseFunctionsException catch (e) {
            AppHelper.setShowLoading(false);
            AppHelper.showAlert(context: context, content: e.message);
          } catch (e) {
            AppHelper.setShowLoading(false);
            if (e is ReownAppKitModalException) return;
            AppHelper.showAlert(context: context, content: 'Failed to refund');
          }
        });
  }
}
