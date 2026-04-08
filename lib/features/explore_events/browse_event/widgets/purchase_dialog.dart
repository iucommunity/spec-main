import 'dart:async';
import 'dart:convert';
import 'package:flutter_stripe/flutter_stripe.dart' hide Card;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:intl/intl.dart';
import 'package:reown_appkit/reown_appkit.dart';
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/helpers/reown_helper.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/blockchain_service.dart';
import 'package:spectraven/core/services/stripe_service.dart';
import 'package:spectraven/design/tokens.dart';

class TicketPurchaseModal extends StatefulWidget {
  final EventModel event;
  final bool isOnline;
  const TicketPurchaseModal({required this.event, this.isOnline = false});

  @override
  State<TicketPurchaseModal> createState() => _TicketPurchaseModalState();
}

class _TicketPurchaseModalState extends State<TicketPurchaseModal> {
  int ticketCount = 1;
  int selectedIndex = 0;
  String? selectedPaymentMethod;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    if (widget.event.payType == "Both") {
      selectedPaymentMethod = "FIAT";
    } else if (widget.event.payType == "USDC") {
      selectedPaymentMethod = "USDC";
    } else {
      selectedPaymentMethod = "FIAT";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text("Purchase Tickets",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center),
        const SizedBox(height: 28),
        SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ticket quantity (hidden for online events - always 1)
              if (!widget.isOnline)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    const Text("How many tickets?",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        )),
                    Row(
                      children: [
                        Expanded(
                          child: CustomDropdown(
                            value: ticketCount,
                            onSelected: (value) {
                              setState(() {
                                ticketCount = value;
                              });
                            },
                            options: List.generate(
                              widget.event.maxTicketsPerUser ?? 10,
                              (index) => MapEntry(
                                (index + 1).toString(),
                                index + 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    const Text("Ticket Quantity",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        )),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.glassFill,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.glassBorder),
                      ),
                      child: const Text(
                        '1 ticket',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 20),
              // Ticket type selection
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  const Text("Select Ticket Type",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      )),
                  Column(
                    children: widget.event.tickets.asMap().entries.map((entry) {
                      final isSelected = selectedIndex == entry.key;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedIndex = entry.key;
                          });
                        },
                        child: AnimatedContainer(
                          duration: AppDurations.fast,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.08)
                                : AppColors.glassFill,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.glassBorder,
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              // Radio indicator
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.textMuted,
                                    width: 2,
                                  ),
                                ),
                                child: isSelected
                                    ? Center(
                                        child: Container(
                                          width: 10,
                                          height: 10,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ShaderMask(
                                      shaderCallback: (bounds) => AppGradients
                                          .primary
                                          .createShader(bounds),
                                      child: Text(
                                        AppHelper.priceToStringByType(
                                          entry.value.price!,
                                          widget.event.payType!,
                                        ),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    if (entry.value.description.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          entry.value.description,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Sales end on ${DateFormat('dd MMM yyyy').format(widget.event.start)}",
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              // Payment method (if "Both")
              if (widget.event.payType == "Both") ...[
                const SizedBox(height: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    const Text("Payment Method",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        )),
                    Row(
                      children: [
                        Expanded(
                          child: CustomDropdown(
                            value: selectedPaymentMethod!,
                            onSelected: (value) {
                              setState(() {
                                selectedPaymentMethod = value;
                              });
                            },
                            options: const [
                              MapEntry("Credit/Debit Card", "FIAT"),
                              MapEntry("Wallet", "USDC"),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Price breakdown
        _buildPriceBreakdown(),
        const SizedBox(height: 20),
        // Checkout button
        GestureDetector(
          onTap: _isProcessing ? null : onCheckout,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: BorderRadius.circular(AppRadii.md),
              boxShadow: AppEffects.glowShadow,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(IconlyLight.bag, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Text(
                  'Checkout',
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
    );
  }

  Widget _buildPriceBreakdown() {
    final ticket = widget.event.tickets[selectedIndex];
    final price = ticket.price ?? 0;
    final subtotal = price * ticketCount;
    final isFiat = selectedPaymentMethod == 'FIAT';
    final serviceFeeRate = isFiat ? 0.015 : 0.02;
    final serviceFee = subtotal * serviceFeeRate;
    final stripeFee = isFiat ? ((subtotal + serviceFee) * 0.029 + 0.30) : 0.0;
    final total = subtotal + serviceFee + stripeFee;
    final fmt = NumberFormat.simpleCurrency(name: 'USD');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        children: [
          _priceRow('Subtotal', fmt.format(subtotal)),
          const SizedBox(height: 8),
          _priceRow(
              'Service fee (${(serviceFeeRate * 100).toStringAsFixed(1)}%)',
              fmt.format(serviceFee)),
          if (isFiat) ...[
            const SizedBox(height: 8),
            _priceRow('Network fee', fmt.format(stripeFee)),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(color: AppColors.glassBorder, height: 1),
          ),
          _priceRow('Total', fmt.format(total), bold: true),
        ],
      ),
    );
  }

  Widget _priceRow(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontSize: 13,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      color: bold ? AppColors.textPrimary : AppColors.textSecondary,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }

  onCheckout() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      if (selectedPaymentMethod == "USDC") {
        await onWalletPay();
      } else {
        await onStripePay();
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  onWalletPay() async {
    String? walletAddress = ReownHelper().getWalletAddress();
    if (walletAddress == null) {
      final result = await AppHelper.showAlert(
        context: context,
        content:
            'You need to connect your wallet to purchase NFT Tickets.\nDo you want to connect now?',
        barrierDismissible: false,
      );
      if (result == "OK") {
        await ReownHelper()
            .appKitModal
            .openModalView(const ReownAppKitModalMainWalletsPage());
        setState(() {
          AuthService.meDetail?.walletAddress =
              ReownHelper().getWalletAddress() ?? '';
        });
      }
      return;
    }
    AppHelper.setShowLoading(true);
    try {
      HttpsCallableResult result = await BlockchainService.generatePermitParams(
        widget.event.contractAddress!,
        widget.event.id,
        selectedIndex,
        ticketCount,
        walletAddress,
      );
      AppHelper.setShowLoading(false);
      final session = ReownHelper().appKitModal.session;
      if (session == null) {
        if (mounted)
          AppHelper.showAlert(
              context: context, content: 'Wallet not connected');
        return;
      }
      final signature = await ReownHelper().appKitModal.request(
            topic: session.topic ?? '',
            chainId: 'eip155:${result.data['params']['domain']['chainId']}',
            request: SessionRequestParams(
              method: 'eth_signTypedData_v4',
              params: [
                session.getAddress('eip155'),
                jsonEncode(result.data['params'])
              ],
            ),
          );
      AppHelper.setShowLoading(true);
      final splitted = AppHelper().splitSignature(signature);
      final uid = AuthService.me?.uid;
      if (uid == null) return;
      final newDoc = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('tickets')
          .doc();
      result = await BlockchainService.generateTransactionParams(
        widget.event.contractAddress!,
        walletAddress,
        'purchase',
        {
          'ticketId': selectedIndex,
          'quantity': ticketCount,
          'deadline': result.data['deadline'],
          'docId': newDoc.id,
          'r': splitted['r'],
          's': splitted['s'],
          'v': splitted['v']
        },
      );
      AppHelper.setShowLoading(false);
      final sig = await ReownHelper().appKitModal.request(
            topic: session.topic ?? '',
            chainId: 'eip155:${result.data['domain']['chainId']}',
            request: SessionRequestParams(
              method: 'eth_signTypedData_v4',
              params: [walletAddress, jsonEncode(result.data)],
            ),
          );

      AppHelper.setShowLoading(true);
      final splitted1 = AppHelper().splitSignature(sig);
      await BlockchainService.relayTransaction(
        result.data['message']['functionSignature'],
        widget.event.contractAddress!,
        walletAddress,
        splitted1,
      );

      await newDoc
          .snapshots()
          .firstWhere((doc) => doc.exists)
          .timeout(const Duration(seconds: 30));
      if (!mounted) return;
      context.pop();
      AppHelper.popAllAndPush(context, route: '/tickets/${newDoc.id}');
    } on ReownAppKitModalException catch (_) {
      // User cancelled wallet interaction
      return;
    } on FirebaseFunctionsException catch (e) {
      String errMsg;
      if ((e.message ?? '').startsWith('ERC')) {
        errMsg = "Not Enough Balance";
      } else {
        errMsg = e.message ?? 'Failed to purchase';
      }
      if (mounted) AppHelper.showAlert(context: context, content: errMsg);
    } on TimeoutException {
      if (mounted) {
        context.pop();
        AppHelper.showAlert(
          context: context,
          content: 'Payment is processing. Check your tickets shortly.',
        );
      }
    } catch (e) {
      if (mounted)
        AppHelper.showAlert(context: context, content: 'Failed to purchase');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  onStripePay() async {
    final uid = AuthService.me?.uid;
    if (uid == null) return;
    String newDocId = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tickets')
        .doc()
        .id;
    AppHelper.setShowLoading(true);
    final result = await StripeService.instance.createPaymentIntent(
      widget.event.id,
      selectedIndex,
      ticketCount,
      newDocId,
    );

    if (result == null) {
      AppHelper.setShowLoading(false);
      if (mounted) {
        AppHelper.showAlert(
          context: context,
          content: 'Failed to create payment intent',
        );
      }
      return;
    }
    bool paymentConfirmed = false;
    try {
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: result['clientSecret'],
          customerId: result['customer'],
          customerEphemeralKeySecret: result['ephemeralKey'],
          merchantDisplayName: 'SpectraVen',
          allowsDelayedPaymentMethods: false,
          // applePay: const PaymentSheetApplePay(
          //   merchantCountryCode: 'US',
          // ),
          // googlePay: const PaymentSheetGooglePay(
          //   merchantCountryCode: 'US',
          //   currencyCode: 'USD',
          //   testEnv: true,
          // ),
          style: ThemeMode.dark,
        ),
      );
      await Future.delayed(const Duration(milliseconds: 500));
      await FirebaseFunctions.instance.httpsCallable('reserveTicket').call({
        'eventId': widget.event.id,
        'ticketId': selectedIndex,
        'quantity': ticketCount
      });
      try {
        await Stripe.instance.presentPaymentSheet();
        paymentConfirmed = true;
      } on StripeException {
        // User explicitly cancelled — safe to release reservation
        AppHelper.setShowLoading(false);
        await FirebaseFunctions.instance
            .httpsCallable('releaseReservedTicket')
            .call({'eventId': widget.event.id});
        return;
      }

      // Payment was confirmed — wait for ticket doc from webhook
      // Do NOT release reservation on timeout; the webhook will handle it
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('tickets')
            .doc(newDocId)
            .snapshots()
            .firstWhere((doc) => doc.exists)
            .timeout(const Duration(seconds: 120));
        if (!mounted) return;
        context.pop();
        AppHelper.popAllAndPush(context, route: '/tickets/$newDocId');
      } on TimeoutException {
        if (mounted) {
          context.pop();
          AppHelper.showAlert(
            context: context,
            content: 'Payment is processing. Check your tickets shortly.',
          );
        }
        return;
      }
    } catch (e) {
      // Only release reservation if payment was NOT confirmed
      if (!paymentConfirmed) {
        try {
          await FirebaseFunctions.instance
              .httpsCallable('releaseReservedTicket')
              .call({'eventId': widget.event.id});
        } catch (releaseErr) {
          debugPrint('Failed to release reserved ticket: $releaseErr');
        }
      }
      String msg = "Failed to purchase";
      if (e is FirebaseFunctionsException && e.message != null) {
        msg = e.message!;
      }
      if (mounted) {
        AppHelper.showAlert(context: context, content: msg);
      }
      return;
    } finally {
      AppHelper.setShowLoading(false);
    }
  }
}
