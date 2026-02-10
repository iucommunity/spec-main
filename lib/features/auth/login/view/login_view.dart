import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/features/auth/login/widget/sso_buttons.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/features/auth/login/widget/push_to_register_button.dart';
import 'package:spectraven/features/auth/login/widget/title_widget.dart';
import 'package:iconly/iconly.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
part "login_view_mixin.dart";

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> with LoginViewMixin {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Container(
        decoration: const BoxDecoration(gradient: AppGradients.background),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const TitleWidget(),
                    const SizedBox(height: 36),

                    // ── Input fields ──
                    Column(
                      children: [
                        _buildGlassInput(
                          label: 'EMAIL',
                          controller: _emailTextEditingController,
                          prefixIcon: Icon(
                            IconlyLight.message,
                            color: AppColors.icon,
                          ),
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 12),
                        _buildGlassInput(
                          label: 'PASSWORD',
                          controller: _passwordTextEditingController,
                          prefixIcon: Icon(
                            IconlyLight.lock,
                            color: AppColors.icon,
                          ),
                          suffixIcon: GestureDetector(
                            onTap: () {
                              setState(() {
                                showPassword = !showPassword;
                              });
                            },
                            child: Icon(
                              showPassword
                                  ? IconlyLight.show
                                  : IconlyLight.hide,
                              color: AppColors.icon,
                            ),
                          ),
                          obscureText: !showPassword,
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.topRight,
                          child: GestureDetector(
                            onTap: () {
                              context.push('/forgot_password');
                            },
                            child: Text(
                              'Forgot your password?',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                height: 1.4,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 21),

                    // ── Sign-in button ──
                    SizedBox(
                      width: double.infinity,
                      child: _buildGradientButton(
                        text: 'SIGN IN',
                        isLoading: isUploading,
                        onPressed: onLogin,
                      ),
                    ),

                    const SizedBox(height: 21),
                    Text(
                      'OR',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        height: 1.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 21),
                    const SSOButtons(),
                    const SizedBox(height: 21),
                    const PushToRegisterButton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Glass-styled input field ──────────────────────────────────────────

  Widget _buildGlassInput({
    required String label,
    required TextEditingController controller,
    Widget? prefixIcon,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: AppEffects.activeBlurSigma * 0.5,
              sigmaY: AppEffects.activeBlurSigma * 0.5,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(color: AppColors.glassBorder, width: 1.5),
              ),
              child: TextField(
                controller: controller,
                obscureText: obscureText,
                keyboardType: keyboardType,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  height: 1.5,
                  color: AppColors.textPrimary,
                ),
                cursorColor: AppColors.primary,
                decoration: InputDecoration(
                  hintStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    height: 1.5,
                    color: AppColors.textMuted,
                  ),
                  prefixIcon: prefixIcon != null
                      ? Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: prefixIcon,
                        )
                      : null,
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 0,
                  ),
                  suffixIcon: suffixIcon != null
                      ? Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: suffixIcon,
                        )
                      : null,
                  suffixIconConstraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 0,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 12,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Gradient CTA button ───────────────────────────────────────────────

  Widget _buildGradientButton({
    required String text,
    required bool isLoading,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: AnimatedOpacity(
        opacity: isLoading ? 0.7 : 1.0,
        duration: AppDurations.fast,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          decoration: BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: BorderRadius.circular(15),
            boxShadow: AppEffects.glowShadow,
          ),
          alignment: Alignment.center,
          child: Stack(
            children: [
              Visibility(
                visible: isLoading,
                maintainAnimation: true,
                maintainState: true,
                maintainSize: true,
                child: Center(
                  child: LoadingAnimationWidget.staggeredDotsWave(
                    color: AppColors.textOnPrimary,
                    size: 20,
                  ),
                ),
              ),
              Visibility(
                visible: !isLoading,
                maintainAnimation: true,
                maintainState: true,
                maintainSize: true,
                child: Center(
                  child: Text(
                    text,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 1.5,
                      color: AppColors.textOnPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
