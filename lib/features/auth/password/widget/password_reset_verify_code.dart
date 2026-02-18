import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:flutter/material.dart';
import 'package:pinput/pinput.dart';
part 'password_reset_verify_code_mixin.dart';

class PasswordResetVerifyCode extends StatefulWidget {
  final String email;
  final TextEditingController pinController;
  final PinTheme pinTheme;
  const PasswordResetVerifyCode(
      {super.key,
      required this.email,
      required this.pinController,
      required this.pinTheme});

  @override
  _VerifyCodeState createState() => _VerifyCodeState();
}

class _VerifyCodeState extends State<PasswordResetVerifyCode>
    with PasswordResetVerifyViewMixin {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              Text(
                'We\'ve sent a verification code to ${widget.email}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 48),
              Material(
                  color: Colors.transparent,
                  child: Pinput(
                    controller: widget.pinController,
                    defaultPinTheme: defaultPinTheme,
                    separatorBuilder: (index) => const SizedBox(width: 8),
                    hapticFeedbackType: HapticFeedbackType.lightImpact,
                    onCompleted: (pin) {
                      debugPrint('onCompleted: $pin');
                    },
                    onChanged: (value) {
                      debugPrint('onChanged: $value');
                    },
                    cursor: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(bottom: 9),
                          width: 22,
                          height: 1,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                    focusedPinTheme: defaultPinTheme.copyWith(
                      decoration: defaultPinTheme.decoration!.copyWith(
                        borderRadius: BorderRadius.circular(AppRadii.xs),
                        border:
                            Border.all(color: AppColors.primary, width: 1.5),
                      ),
                    ),
                    submittedPinTheme: defaultPinTheme.copyWith(
                      decoration: defaultPinTheme.decoration!.copyWith(
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                        border:
                            Border.all(color: AppColors.primary, width: 1.5),
                      ),
                    ),
                    errorPinTheme: defaultPinTheme.copyBorderWith(
                      border: Border.all(color: AppColors.error),
                    ),
                  )),
              const SizedBox(height: 32),
              Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                      onTap: onResend,
                      child: const Text(
                        'Resend Code',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primary,
                        ),
                      ))),
            ],
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }
}
