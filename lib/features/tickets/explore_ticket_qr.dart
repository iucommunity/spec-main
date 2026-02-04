import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:dotted_line/dotted_line.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/helpers/reown_helper.dart';

import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/blockchain_service.dart';
import 'package:spectraven/core/services/event_service.dart';
import 'package:spectraven/features/tickets/process_tip.dart';
import 'package:flutter/cupertino.dart';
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
  Map<String, dynamic> ticketData = Map<String, dynamic>();
  late Timer timer;
  String qrData = "";
  getTicketQR() async {
    final result = await FirebaseFunctions.instance
        .httpsCallable('getTicketQR')
        .call(widget.ticketId);
    if (!mounted) return;
    setState(() {
      qrData = result.data;
    });
  }

  @override
  void initState() {
    ticketDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(AuthService.me!.uid)
        .collection('tickets')
        .doc(widget.ticketId)
        .get();
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 30), (t) {
      getTicketQR();
    });
    getTicketQR();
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
    return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          middle: Text("Your Ticket"),
          trailing: (!ticketData.isEmpty && ticketData['used'] == false)
              ? CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: onRefund,
                  child: const Icon(
                    CupertinoIcons.arrow_uturn_left,
                    size: 22,
                  ),
                )
              : null,
        ),
        child: SafeArea(
            child: Padding(
                padding:
                    EdgeInsetsGeometry.symmetric(horizontal: 24, vertical: 16),
                child: FutureBuilder(
                    future: ticketDoc,
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(
                            child: CupertinoActivityIndicator());
                      }
                      if (!snapshot.data!.exists) {
                        return Container();
                      }
                      ticketData =
                          snapshot.data!.data() as Map<String, dynamic>;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        setState(() {});
                      });
                      final eventData = ticketData['event'];
                      return Stack(
                        fit: StackFit.expand,
                        alignment: Alignment.center,
                        children: [
                          Container(
                            constraints: const BoxConstraints(maxWidth: 320),
                            padding: const EdgeInsets.all(32),
                            decoration: BoxDecoration(
                              color: ColorConstants.primaryBlue,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                qrData.isEmpty
                                    ? const LoadingOverlay()
                                    : Container(
                                        padding: const EdgeInsets.all(8),
                                        child: QrImageView(data: qrData),
                                      ),
                                const SizedBox(
                                  height: 20,
                                ),
                                DottedLine(
                                  direction: Axis.horizontal,
                                  lineLength: double.infinity,
                                  lineThickness: 1.0,
                                  dashLength: 6.0,
                                  dashColor: Colors.black,
                                  dashGapLength: 4.0,
                                ),
                                const SizedBox(height: 40),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      eventData['name'],
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      children: [
                                        Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Date: ',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                              Text(
                                                DateFormat('MMM dd, y').format(
                                                    eventData['start']
                                                        .toDate()),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                            ]),
                                        const SizedBox(
                                          width: 12,
                                        ),
                                        Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Time: ',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                              Text(
                                                DateFormat('hh:mm a').format(
                                                    eventData['start']
                                                        .toDate()),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                            ]),
                                        const SizedBox(
                                          width: 12,
                                        ),
                                        Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Price: ',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                              Text(
                                                ticketData['is_fiat'] == true
                                                    ? NumberFormat
                                                        .compactSimpleCurrency(
                                                        name: 'USD',
                                                      ).format(
                                                        ticketData['price'])
                                                    : '${ticketData['price']}USDC',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                            ]),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'Location: ',
                                      style: TextStyle(
                                        fontSize: 12,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    Text(
                                      eventData['venue_title'] ?? 'Not Set',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'Number of people: ',
                                      style: TextStyle(
                                        fontSize: 12,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    Text(
                                      ticketData['quantity'].toString(),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(
                                      height: 50,
                                    )
                                  ],
                                )
                              ],
                            ),
                          ),
                          Positioned(
                            top: 180,
                            left: 0,
                            child: Container(
                              width: 24,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: ColorConstants.backgroundColor,
                                borderRadius: BorderRadius.only(
                                  topRight: Radius.circular(24),
                                  bottomRight: Radius.circular(24),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 180,
                            right: 0,
                            child: Container(
                              width: 24,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: ColorConstants.backgroundColor,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(24),
                                  bottomLeft: Radius.circular(24),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }))));
  }

  onRefund() async {
    AppHelper.showAlert(
        context: context,
        content: 'Are you sure you want a refund?',
        showCancelButton: true,
        onOkPressed: () async {
          if (ticketData['is_fiat']) {
            AppHelper.setShowLoading(true);
            try {
              print('------------1');
              await EventService.refundTicket(widget.ticketId);
              print('------------2');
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

            FirebaseFirestore.instance
                .collection('users')
                .doc(AuthService.me!.uid)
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
