import 'dart:convert';
import 'package:flutter_stripe/flutter_stripe.dart' hide Card;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:reown_appkit/reown_appkit.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/helpers/reown_helper.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/blockchain_service.dart';
import 'package:spectraven/core/services/stripe_service.dart';

class TicketPurchaseModal extends StatefulWidget {
  final EventModel event;
  const TicketPurchaseModal({super.key, required this.event});

  @override
  State<TicketPurchaseModal> createState() => _TicketPurchaseModalState();
}

class _TicketPurchaseModalState extends State<TicketPurchaseModal> {
  int ticketCount = 1;
  int selectedIndex = 0;
  String? selectedPaymentMethod;

  @override
  void initState() {
    super.initState();
    // Initialize payment method based on event payType
    if (widget.event.payType == "Both") {
      selectedPaymentMethod = "FIAT"; // Default to Credit/Debit Card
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
        Text("Purchase Tickets",
            style: TextStyles.h4, textAlign: TextAlign.center),
        const SizedBox(height: 32),
        SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  const Text("How many tickets?", style: TextStyles.text),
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
                            widget.event.maxTicketsPerUser!,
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
              ),
              const SizedBox(height: 20),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  const Text("Select Ticket Type", style: TextStyles.text),
                  Column(
                    children: widget.event.tickets.asMap().entries.map((entry) {
                      return Card(
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: selectedIndex == entry.key
                                ? ColorConstants.primaryBlue
                                : Colors.transparent,
                          ),
                        ),
                        child: ListTile(
                          onTap: () {
                            setState(() {
                              selectedIndex = entry.key;
                            });
                          },
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 10),
                          title: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShaderMask(
                                shaderCallback: (bounds) => ColorConstants
                                    .gradient
                                    .createShader(bounds),
                                child: Text(
                                  AppHelper.priceToStringByType(
                                    entry.value.price!,
                                    widget.event.payType!,
                                  ),
                                  style: const TextStyle(
                                    color: Color(0xFFFF1DA5),
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                  "Sales end on ${DateFormat('dd MMM yyyy').format(widget.event.start)}",
                                  style: TextStyles.textSmall),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              if (widget.event.payType == "Both") ...[
                const SizedBox(height: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    const Text("Payment Method", style: TextStyles.text),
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
        const SizedBox(
          height: 16,
        ),
        SizedBox(
          width: double.infinity,
          child: ActionButton(
            buttonText: "Checkout",
            isActive: true,
            onPressed: onCheckout,
          ),
        ),
      ],
    );
  }

  onCheckout() async {
    if (selectedPaymentMethod == "USDC") {
      onWalletPay();
    } else {
      onStripePay();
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
          AuthService.meDetail!.walletAddress =
              ReownHelper().getWalletAddress() ?? '';
        });
      }
      return;
    }
    AppHelper.setShowLoading(true);
    try {
      HttpsCallableResult result = await BlockchainService.generatePermitParams(
        widget.event.contractAddress!,
        widget.event.tickets[selectedIndex].price! * ticketCount,
        walletAddress,
      );
      AppHelper.setShowLoading(false);
      final signature = await ReownHelper().appKitModal.request(
            topic: ReownHelper().appKitModal.session!.topic ?? '',
            chainId: 'eip155:${result.data['params']['domain']['chainId']}',
            request: SessionRequestParams(
              method: 'eth_signTypedData_v4',
              params: [
                ReownHelper().appKitModal.session!.getAddress('eip155'),
                jsonEncode(result.data['params'])
              ],
            ),
          );
      AppHelper.setShowLoading(true);
      final splitted = AppHelper().splitSignature(signature);
      final newDoc = FirebaseFirestore.instance
          .collection('users')
          .doc(AuthService.me!.uid)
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
            topic: ReownHelper().appKitModal.session!.topic ?? '',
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
          .timeout(const Duration(seconds: 15));
      context.pop();
      AppHelper.popAllAndPush(context, route: '/tickets/${newDoc.id}');
    } on ReownAppKitModalException catch (_) {
    } on FirebaseFunctionsException catch (e) {
      String errMsg;
      if ((e.message ?? '').startsWith('ERC')) {
        errMsg = "Not Enough Balance";
      } else {
        errMsg = e.message ?? 'Failed to purchase';
      }
      AppHelper.showAlert(context: context, content: errMsg);
    } catch (e) {
      AppHelper.showAlert(context: context, content: 'Failed to purchase');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  onStripePay() async {
    String? walletAddress = ReownHelper().getWalletAddress();
    if (walletAddress == null) {
      final result = await AppHelper.showAlert(
        context: context,
        content:
            'You need to connect your wallet to purchase NFT tickets.\nDo you want to connect now?',
        barrierDismissible: false,
      );
      if (result == "OK") {
        await ReownHelper()
            .appKitModal
            .openModalView(const ReownAppKitModalMainWalletsPage());
        setState(() {
          AuthService.meDetail!.walletAddress =
              ReownHelper().getWalletAddress() ?? '';
        });
      }
      return;
    }
    String newDocId = FirebaseFirestore.instance
        .collection('users')
        .doc(AuthService.me!.uid)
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
      AppHelper.showAlert(
        context: context,
        content: 'Failed to create payment intent',
      );
      return;
    }
    try {
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: result['clientSecret'],
          customerId: result['customer'],
          customerEphemeralKeySecret: result['ephemeralKey'],
          merchantDisplayName: "John Doe",
          allowsDelayedPaymentMethods: false,
          applePay: const PaymentSheetApplePay(
            merchantCountryCode: 'US',
          ),
          googlePay: const PaymentSheetGooglePay(
            merchantCountryCode: 'US',
            currencyCode: 'USD',
            testEnv: true,
          ),
          style: ThemeMode.light,
        ),
      );
      await FirebaseFunctions.instance.httpsCallable('reserveTicket').call({
        'eventId': widget.event.id,
        'ticketId': selectedIndex,
        'quantity': ticketCount
      });
      try {
        await Stripe.instance.presentPaymentSheet();
      } on StripeException {
        AppHelper.setShowLoading(false);
        await FirebaseFunctions.instance
            .httpsCallable('releaseReservedTicket')
            .call({'eventId': widget.event.id});
        return;
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(AuthService.me!.uid)
          .collection('tickets')
          .doc(newDocId)
          .snapshots()
          .firstWhere((doc) => doc.exists)
          .timeout(const Duration(seconds: 15));
      context.pop();
      AppHelper.popAllAndPush(context, route: '/tickets/$newDocId');
    } catch (e) {
      String msg = "Failed to purchase";
      if (e is FirebaseFunctionsException && e.message != null) {
        msg = e.message!;
      }
      AppHelper.showAlert(context: context, content: msg);
      return;
    } finally {
      AppHelper.setShowLoading(false);
    }
  }
}
