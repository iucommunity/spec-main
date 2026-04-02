import 'package:flutter/material.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/push_notification_service.dart';
import 'package:spectraven/design/design_system.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';

part 'verify_mixin.dart';

class VerifyView extends StatefulWidget {
  final String userId;
  final String email;
  const VerifyView({required this.userId, required this.email, super.key});

  @override
  State<VerifyView> createState() => _VerifyView();
}

class _VerifyView extends State<VerifyView> with VerifyViewMixin {
  @override
  Widget build(context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: AppScaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
        ),
        extendBodyBehindAppBar: true,
        body: SafeArea(
          top: false,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                children: [
                  // ── Mail icon ──
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppGradients.primary,
                      boxShadow: AppEffects.glowShadow,
                    ),
                    child: const Icon(
                      Icons.mark_email_read_rounded,
                      color: AppColors.textOnPrimary,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ── Title ──
                  const Text(
                    'Check Your Email',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Subtitle ──
                  const Text(
                    'We\'ve sent a verification code to',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // ── PIN input ──
                  Pinput(
                    controller: pinController,
                    focusNode: focusNode,
                    length: 4,
                    defaultPinTheme: _defaultPinTheme,
                    separatorBuilder: (index) => const SizedBox(width: 8),
                    hapticFeedbackType: HapticFeedbackType.lightImpact,
                    onCompleted: (pin) => debugPrint('onCompleted: $pin'),
                    onChanged: (value) => debugPrint('onChanged: $value'),
                    cursor: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(bottom: 9),
                          width: 22,
                          height: 2,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ],
                    ),
                    focusedPinTheme: _defaultPinTheme.copyWith(
                      decoration: _defaultPinTheme.decoration!.copyWith(
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                        border: Border.all(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                    submittedPinTheme: _defaultPinTheme.copyWith(
                      decoration: _defaultPinTheme.decoration!.copyWith(
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                        border: Border.all(
                          color: AppColors.primaryLight,
                          width: 1.5,
                        ),
                      ),
                    ),
                    errorPinTheme: _defaultPinTheme.copyBorderWith(
                      border: Border.all(color: AppColors.error),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Resend link ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Didn\'t receive the code?',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: onResend,
                        behavior: HitTestBehavior.opaque,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            'Resend',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 48),

                  // ── Verify button ──
                  SizedBox(
                    width: double.infinity,
                    child: MyButton(
                      isDoingAction: isUploading,
                      onPressed: onVerify,
                      buttonText: 'Verify',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
