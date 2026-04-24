import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:dotted_line/dotted_line.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/components/new/my_button.dart';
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
  String _dynamicCode = "";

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
        final isPast = eventEnd != null && eventEnd.toDate().isBefore(DateTime.now());
        if (used || isPast) {
          setState(() => _isUsedOrPast = true);
          timer.cancel();
          return doc;
        }
        // Listen to dynamic code changes for paid online events
        final event = data['event'] as Map<String, dynamic>? ?? {};
        final isOnline = event['is_online'] as bool? ?? false;
        final payType = event['pay_type'] as String?;
        if (isOnline && payType != 'Free') {
          FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('tickets')
              .doc(widget.ticketId)
              .snapshots()
              .listen((snapshot) {
            if (mounted && snapshot.exists) {
              final updatedCode = snapshot.data()?['dynamic_security_code'] as String? ?? '';
              if (updatedCode.isNotEmpty && updatedCode != _dynamicCode) {
                setState(() {
                  _dynamicCode = updatedCode;
                });
              }
            }
          });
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
                  final isOnline = eventData['is_online'] as bool? ?? false;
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
                                child: _isUsedOrPast
                                    ? Container(
                                        padding: const EdgeInsets.all(24),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                              AppRadii.sm),
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              ticketData['used'] == true
                                                  ? Icons.check_circle_rounded
                                                  : Icons.event_busy_rounded,
                                              size: 80,
                                              color: ticketData['used'] == true
                                                  ? AppColors.primary
                                                  : AppColors.error,
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              ticketData['used'] == true
                                                  ? 'Ticket Used'
                                                  : 'Event Ended',
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w700,
                                                color: ticketData['used'] == true
                                                    ? AppColors.primary
                                                    : AppColors.error,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              ticketData['used'] == true
                                                  ? 'This ticket has already been scanned'
                                                  : 'This event has ended',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : isOnline
                                        ? _buildOnlineEventSection(eventData, ticketData)
                                        : qrData.isEmpty
                                            ? const SizedBox(
                                                height: 200,
                                                child: LoadingOverlay())
                                            : Container(
                                                padding: const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius: BorderRadius.circular(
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

  Widget _buildOnlineEventSection(
      Map<String, dynamic> eventData, Map<String, dynamic> ticketData) {
    final payType = eventData['pay_type'] as String?;
    final isPaid = payType != 'Free';

    if (isPaid) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Security Code',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _dynamicCode.isNotEmpty ? _dynamicCode : 'Loading...',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    onPressed: _dynamicCode.isNotEmpty
                        ? () {
                            Clipboard.setData(
                                ClipboardData(text: _dynamicCode));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Code copied to clipboard'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        : null,
                    icon: const Icon(Icons.copy, size: 20),
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Code refreshes every 10 seconds',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(height: 16),
            MyButton(
              onPressed: () {
                _showCodeVerificationDialog(context);
              },
              buttonText: 'Join Event',
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 48,
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            const Text(
              'No Code Required',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'This is a free online event',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }
  }

  void _showCodeVerificationDialog(BuildContext context) {
    final codeController = TextEditingController();
    bool isVerifying = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: const Text('Enter Security Code'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: codeController,
                textAlign: TextAlign.center,
                enabled: !isVerifying,
                decoration: InputDecoration(
                  hintText: 'Enter code',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                  suffixIcon: isVerifying
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(
                                AppColors.primary,
                              ),
                            ),
                          ),
                        )
                      : null,
                ),
                style: const TextStyle(
                  fontSize: 18,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Current code: $_dynamicCode',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isVerifying ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: isVerifying
                  ? null
                  : () async {
                      setState(() => isVerifying = true);
                      final nav = Navigator.of(dialogContext);
                      final router = GoRouter.of(dialogContext);
                      final scaffoldMessenger = ScaffoldMessenger.of(dialogContext);
                      try {
                        await FirebaseFunctions.instance
                            .httpsCallable('validateDynamicSecurityCode')
                            .call({
                          'ticketId': widget.ticketId,
                          'code': codeController.text.trim(),
                        });

                        if (!mounted) return;
                        nav.pop();

                        final eventId = ticketData['event']?['id'] as String?;
                        if (eventId != null && mounted) {
                          router.push('/online_event_live/$eventId');
                        }
                      } catch (e) {
                        setState(() => isVerifying = false);
                        if (!mounted) return;
                        scaffoldMessenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              e.toString().contains('permission-denied')
                                  ? 'Invalid code'
                                  : 'Verification failed',
                            ),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    },
              child: const Text('Verify'),
            ),
          ],
        ),
      ),
    );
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
