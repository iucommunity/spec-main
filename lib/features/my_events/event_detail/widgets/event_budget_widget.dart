import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:iconly/iconly.dart';
import 'package:intl/intl.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/models/expense_model.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/add_budget_dialog.dart';

class EventBudgetWidget extends StatefulWidget {
  final EventModel event;
  final bool isEditable;

  const EventBudgetWidget({
    required this.event,
    required this.isEditable,
    super.key,
  });

  @override
  State<EventBudgetWidget> createState() => _EventBudgetWidgetState();
}

class _EventBudgetWidgetState extends State<EventBudgetWidget> {
  bool showExpenses = true;

  @override
  Widget build(BuildContext context) {
    final expenses = [...widget.event.expenses];

    double utilized = expenses.fold(0, (val, e) => val + e.amount);
    double progress = widget.event.budget == 0
        ? 0
        : (utilized / widget.event.budget).clamp(0, 1);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.glassBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            _buildHeader(),
            _buildBudgetProgress(progress, utilized),
            if (showExpenses && expenses.isNotEmpty)
              Column(
                children:
                    expenses.map((exp) => _buildExpenseItem(exp)).toList(),
              ),
          ]),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Text(
          'Expenses',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const Spacer(),
        if (widget.isEditable)
          IconButton(
            icon: const Icon(Icons.add, color: AppColors.primary),
            iconSize: 24,
            visualDensity: VisualDensity.compact,
            onPressed: () {
              AppHelper.showPopup(
                context,
                AddBudgetDialog(eventId: widget.event.id),
              );
            },
          ),
        IconButton(
          icon: Icon(
            showExpenses ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            color: AppColors.textSecondary,
          ),
          iconSize: 24,
          visualDensity: VisualDensity.compact,
          onPressed: () => setState(() => showExpenses = !showExpenses),
        ),
      ],
    );
  }

  Widget _buildBudgetProgress(double progress, double utilized) {
    final formatter = NumberFormat("#,##0.00", "en_US");
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 8,
          width: double.infinity,
          child: LinearProgressIndicator(
            value: progress,
            color: AppColors.primary,
            backgroundColor: AppColors.secondary,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              "\$${formatter.format(utilized)}",
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const Spacer(),
            Text(
              "\$${formatter.format(widget.event.budget)}",
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildExpenseItem(ExpenseModel expense) {
    return Row(
      spacing: 16,
      children: [
        Text(
          "\$${expense.amount.toStringAsFixed(2)}",
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
        Expanded(
          child: Text(
            expense.name,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (widget.isEditable)
          IconButton(
            onPressed: () async {
              setState(() {
                widget.event.expenses.remove(expense);
              });
              try {
                await FirebaseFirestore.instance
                    .collection('events')
                    .doc(widget.event.id)
                    .update({
                  'expenses':
                      widget.event.expenses.map((e) => e.toMap()).toList(),
                });
              } catch (e) {
                AppHelper.showAlert(
                  context: context,
                  content: 'Failed to delete expense',
                );
              }
            },
            icon: const Icon(IconlyLight.delete, color: AppColors.error),
          )
      ],
    );
  }
}
