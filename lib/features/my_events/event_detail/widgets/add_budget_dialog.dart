import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/models/expense_model.dart';
import 'package:spectraven/design/tokens.dart';

class AddBudgetDialog extends StatefulWidget {
  final String eventId;
  const AddBudgetDialog({required this.eventId, super.key});

  @override
  State<AddBudgetDialog> createState() => _AddBudgetDialogState();
}

class _AddBudgetDialogState extends State<AddBudgetDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 16,
      children: [
        const Text(
          "Add Expense",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        MyInput(
          label: 'EXPENSE NAME',
          placeholder: 'Venue Booking',
          controller: _nameController,
        ),
        MyInput(
          label: "AMOUNT",
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'(^\d*\.?\d*)'))
          ],
          controller: _amountController,
          prefixIcon: const Icon(
            Icons.attach_money,
            color: AppColors.icon,
          ),
        ),
        const SizedBox(height: 20),
        Row(
          spacing: 16,
          children: [
            Expanded(
              child: ActionButton(
                buttonText: "OK",
                onPressed: () async {
                  if (_nameController.text.isEmpty ||
                      _amountController.text.isEmpty) {
                    AppHelper.showAlert(
                        context: context, content: 'All fields are required');
                    return;
                  }

                  final double? amount =
                      double.tryParse(_amountController.text.trim());
                  if (amount == null || amount <= 0) {
                    AppHelper.showAlert(
                        context: context, content: 'Enter a valid amount');
                    return;
                  }

                  try {
                    await FirebaseFirestore.instance
                        .collection('events')
                        .doc(widget.eventId)
                        .update({
                      'expenses': FieldValue.arrayUnion([
                        ExpenseModel(
                          name: _nameController.text.trim(),
                          amount: amount,
                        ).toMap()
                      ])
                    });
                    if (context.mounted) context.pop();
                  } catch (e) {
                    if (context.mounted) {
                      AppHelper.showAlert(
                          context: context, content: 'Failed to add expense');
                    }
                  }
                },
              ),
            ),
            Expanded(
              child: ActionButton(
                isActive: false,
                buttonText: "Cancel",
                onPressed: () => context.pop(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
