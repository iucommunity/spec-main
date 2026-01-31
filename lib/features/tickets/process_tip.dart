import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/helpers/extension.dart';

import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/firebase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TipModal extends StatefulWidget {
  const TipModal({super.key});

  @override
  _TipModalState createState() => _TipModalState();
}

class _TipModalState extends State<TipModal> {
  double? selectedAmount;
  final TextEditingController _customAmountController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    bool isValidInput = selectedAmount != null ||
        (double.tryParse(_customAmountController.text) ?? 0) > 0;

    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Leave a Tip',
            style: TextStyles.h3,
          ),
          const SizedBox(height: 20),
          Text(
            'We appreciate you using SpectraVen. If you enjoyed the experience, consider leaving a tip to support the platform.',
            textAlign: TextAlign.center,
            style: TextStyles.h5,
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildTipButton(1),
              const SizedBox(width: 16),
              _buildTipButton(5),
              const SizedBox(width: 16),
              _buildTipButton(10),
            ],
          ),
          const SizedBox(height: 20),
          MyInput(
            placeholder: 'Enter Custom Amount',
            controller: _customAmountController,
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))
            ],
            onChange: (value) {
              setState(() {
                if (value.isNotEmpty) {
                  selectedAmount = null; // Deselect preset buttons
                }
              });
            },
          ),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
                child: ActionButton(
                    buttonText: 'Confirm',
                    isActive: isValidInput,
                    onPressed:
                        isValidInput ? () => _processTip(context) : null)),
            const SizedBox(width: 16),
            Expanded(
                child: ActionButton(
                    buttonText: 'Cancel',
                    isActive: false,
                    onPressed: () => Navigator.pop(context))),
          ])
        ],
      ),
    );
  }

  Widget _buildTipButton(double amount) {
    bool isSelected =
        selectedAmount == amount && _customAmountController.text.isEmpty;
    return Expanded(
        child: ActionButton(
            buttonText: "\$${amount.toReadableString()}",
            isActive: isSelected,
            onPressed: () {
              setState(() {
                selectedAmount = amount;
                _customAmountController
                    .clear(); // Clear custom input when preset is selected
              });
            }));
  }

  void _processTip(BuildContext context) async {
    double tipAmount =
        selectedAmount ?? (double.tryParse(_customAmountController.text) ?? 0);
    AppHelper.setShowLoading(true);
    final result = await FirebaseService.chargeTip(tipAmount);
    AppHelper.setShowLoading(false);
    if (result['success']) {
      AppHelper.showAlert(
          context: context, title: 'Thank you for your support!!!');
      Navigator.pop(context);
    } else {
      AppHelper.showAlert(context: context, content: 'Failed to tip');
    }
  }
}
