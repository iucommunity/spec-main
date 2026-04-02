import 'package:iconly/iconly.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/design/tokens.dart';

class ConfirmEmail extends StatelessWidget {
  final TextEditingController emailController;
  const ConfirmEmail({super.key, required this.emailController});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text(
        'Please enter your email address to request a password reset',
        style: TextStyle(
          fontSize: 14,
          color: AppColors.textSecondary,
          height: 1.5,
        ),
      ),
      const SizedBox(height: 26),
      MyInput(
          label: 'EMAIL',
          controller: emailController,
          prefixIcon: const Icon(
            IconlyLight.message,
            color: AppColors.icon,
          ),
          keyboardType: TextInputType.emailAddress)
    ]);
  }
}
