import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/material.dart';

class ViewTransactionHistory extends StatefulWidget {
  const ViewTransactionHistory({super.key});

  @override
  _ViewTransactionHistoryState createState() => _ViewTransactionHistoryState();
}

class _ViewTransactionHistoryState extends State<ViewTransactionHistory> {
  final query = FirebaseFirestore.instance
      .collection('users')
      .doc(AuthService.me!.uid)
      .collection('transactions')
      .orderBy('created_at', descending: true);

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          middle: Text("Transactions"),
        ),
        child: SafeArea(
            child: FirestoreListView.separated(
                query: query,
                padding: EdgeInsetsGeometry.symmetric(horizontal: 24),
                shrinkWrap: true,
                loadingBuilder: (context) => const LoadingOverlay(),
                errorBuilder: (context, obj, trace) => const NoDataWidget(
                      text: "Error getting transactions",
                    ),
                emptyBuilder: (context) =>
                    const NoDataWidget(text: 'No Transactions'),
                itemBuilder: (context, snapshot) {
                  final transaction = snapshot.data();
                  final date = transaction['created_at'].toDate();
                  var quantity;
                  var amount;
                  if (transaction['type'] == 'fund') {
                  } else {
                    quantity = transaction['quantity'];
                    amount = transaction['price'] * quantity;
                  }
                  if (transaction['type'] == 'refund' &&
                      transaction['is_fiat']) {
                    amount = transaction['actual_amount'] / 100;
                  }
                  return Card.outlined(
                      color: ColorConstants.backgroundColor,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      elevation: 5,
                      child: Padding(
                          padding: EdgeInsetsGeometry.all(16),
                          child: Row(children: [
                            Expanded(
                                child: Text(
                                    transaction['type'] == 'refund'
                                        ? 'Refund of ${quantity} ticket${quantity == 1 ? '' : 's'} (${transaction['is_fiat'] == true ? NumberFormat.compactSimpleCurrency(name: 'USD').format(amount) : "${AppHelper.formatDouble(amount)}USDC"}) for the ${transaction['event']['name']} has been successfully initiated.'
                                        : transaction['type'] == 'refund-fail'
                                            ? 'Refund of ${quantity} ticket${quantity == 1 ? '' : 's'} (${transaction['is_fiat'] == true ? NumberFormat.compactSimpleCurrency(name: 'USD').format(amount) : "${AppHelper.formatDouble(amount)}USDC"}) for the ${transaction['event']['name']} has failed.'
                                            : transaction['type'] == 'purchase'
                                                ? 'Purchased ${quantity} ticket${quantity == 1 ? '' : 's'} (${transaction['is_fiat'] == true ? NumberFormat.compactSimpleCurrency(name: 'USD').format(amount) : "${AppHelper.formatDouble(amount)}USDC"}) for the ${transaction['event']['name']}'
                                                : 'Received fund for ${transaction['event']['name']}.\n${AppHelper.formatDouble(transaction['usdc_amount'])}USDC\n${NumberFormat.compactSimpleCurrency(name: 'USD').format(transaction['fiat_amount'] / 100)}',
                                    style: TextStyles.h5)),
                            const SizedBox(width: 16),
                            Text(
                                "${DateFormat('hh:mm a').format(date)}\n${DateFormat('dd MMM, y').format(date)}",
                                textAlign: TextAlign.center,
                                style: TextStyles.textSmall)
                          ])));
                },
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12))));
  }
}
