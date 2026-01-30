import 'package:iconly/iconly.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class ConfirmEmail extends StatelessWidget {
  final TextEditingController emailController;
  const ConfirmEmail({super.key, required this.emailController});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        'Please enter your email address to request a password reset',
        style: TextStyles.s13w400,
      ),
      const SizedBox(height: 26),
      MyInput(
          label: 'EMAIL',
          controller: emailController,
          prefixIcon: Icon(
            IconlyLight.message,
            color: ColorConstants.icon,
          ),
          keyboardType: TextInputType.emailAddress)
    ]);
  }
}
