import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/constants/app_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/features/auth/password/widget/confirm_email.dart';
import 'package:spectraven/features/auth/password/widget/password_reset_verify_code.dart';
import 'package:spectraven/features/auth/password/widget/update_password_view.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';
part "forgot_password_view_mixin.dart";

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});
  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView>
    with ForgotPasswordViewMixin {
  @override
  Widget build(BuildContext context) {
    final stepLabels = ['Enter Email', 'Verify Code', 'New Password'];
    return GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: AppScaffold(
            appBar: const GlassAppBar(title: 'Reset Password'),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: AppSpacing.screenPadding,
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    // Step indicator
                    Row(
                      children: List.generate(3, (i) {
                        final isActive = i <= step;
                        final isCurrent = i == step;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                                right: i < 2 ? 8 : 0),
                            child: Column(
                              children: [
                                AnimatedContainer(
                                  duration: AppDurations.fast,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    borderRadius:
                                        BorderRadius.circular(100),
                                    gradient: isActive
                                        ? AppGradients.primary
                                        : null,
                                    color: isActive
                                        ? null
                                        : AppColors.glassBorder,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  stepLabels[i],
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: isCurrent
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: isCurrent
                                        ? AppColors.textPrimary
                                        : AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 40),
                    step == 0
                        ? ConfirmEmail(emailController: emailController)
                        : step == 1
                            ? PasswordResetVerifyCode(
                                email: emailController.text,
                                pinController: pinController,
                                pinTheme: defaultPinTheme)
                            : UpdatePasswordView(
                                confirmController: confirmController,
                                passwordController: passwordController),
                    const SizedBox(height: 48),
                    SizedBox(
                        width: double.infinity,
                        child: MyButton(
                            isDoingAction: isUploading,
                            onPressed: onContinue,
                            buttonText: step == 0
                                ? "Continue"
                                : step == 1
                                    ? "Verify"
                                    : "Update Password"))
                  ],
                ),
              ),
            )));
  }
}
