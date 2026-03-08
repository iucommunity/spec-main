import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';

class ViewTransactionHistory extends StatefulWidget {
  const ViewTransactionHistory({super.key});

  @override
  _ViewTransactionHistoryState createState() => _ViewTransactionHistoryState();
}

class _ViewTransactionHistoryState extends State<ViewTransactionHistory> {
  final _anim = ListAnimationTracker();
  final query = FirebaseFirestore.instance
      .collection('users')
      .doc(AuthService.me!.uid)
      .collection('transactions')
      .orderBy('created_at', descending: true);

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: AppBar(
          title: const Text("Transactions",
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
        ),
        body: FirestoreListView.separated(
            query: query,
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            shrinkWrap: true,
            loadingBuilder: (context) => const LoadingOverlay(),
            errorBuilder: (context, obj, trace) => const NoDataWidget(
                  text: "Error getting transactions",
                ),
            emptyBuilder: (context) =>
                const NoDataWidget(text: 'No Transactions'),
            itemBuilder: (context, snapshot) {
              final transaction = snapshot.data();
              final date = (transaction['created_at'] as Timestamp?)?.toDate() ?? DateTime.now();
              final event = transaction['event'] as Map<String, dynamic>? ?? {};
              final eventName = event['name'] as String? ?? 'Event';
              var quantity;
              var amount;
              if (transaction['type'] == 'fund') {
              } else {
                quantity = transaction['quantity'] ?? 0;
                amount = (transaction['price'] ?? 0) * quantity;
              }
              if (transaction['type'] == 'refund' &&
                  transaction['is_fiat']) {
                amount = transaction['actual_amount'] / 100;
              }

              final type = transaction['type'] as String;
              final IconData icon;
              final Color iconColor;
              if (type == 'purchase') {
                icon = Icons.shopping_cart_outlined;
                iconColor = AppColors.primary;
              } else if (type == 'fund') {
                icon = Icons.account_balance_wallet_outlined;
                iconColor = AppColors.success;
              } else if (type == 'refund') {
                icon = Icons.replay_rounded;
                iconColor = AppColors.warning;
              } else {
                icon = Icons.error_outline_rounded;
                iconColor = AppColors.error;
              }

              return _anim.wrap(Container(
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                      ),
                      child: Icon(icon, color: iconColor, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            transaction['type'] == 'refund'
                                ? 'Refund of $quantity ticket${quantity == 1 ? '' : 's'} (${transaction['is_fiat'] == true ? NumberFormat.compactSimpleCurrency(name: 'USD').format(amount) : "${AppHelper.formatDouble(amount)}USDC"}) for the ${eventName} has been successfully initiated.'
                                : transaction['type'] == 'refund-fail'
                                    ? 'Refund of $quantity ticket${quantity == 1 ? '' : 's'} (${transaction['is_fiat'] == true ? NumberFormat.compactSimpleCurrency(name: 'USD').format(amount) : "${AppHelper.formatDouble(amount)}USDC"}) for the ${eventName} has failed.'
                                    : transaction['type'] == 'purchase'
                                        ? 'Purchased $quantity ticket${quantity == 1 ? '' : 's'} (${transaction['is_fiat'] == true ? NumberFormat.compactSimpleCurrency(name: 'USD').format(amount) : "${AppHelper.formatDouble(amount)}USDC"}) for the ${eventName}'
                                        : 'Received fund for ${eventName}.\n${AppHelper.formatDouble(transaction['usdc_amount'])}USDC\n${NumberFormat.compactSimpleCurrency(name: 'USD').format((transaction['fiat_amount'] ?? 0) / 100)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textPrimary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${DateFormat('hh:mm a').format(date)}  ·  ${DateFormat('dd MMM, y').format(date)}",
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  ])));
            },
            separatorBuilder: (context, index) =>
                const SizedBox(height: 12)));
  }
}
