part of "forgot_password_view.dart";

mixin ForgotPasswordViewMixin on State<ForgotPasswordView> {
  int step = 0;
  TextEditingController emailController = TextEditingController();
  late final TextEditingController pinController;
  late final FocusNode focusNode;
  late TextEditingController passwordController;
  late TextEditingController confirmController;
  bool isUploading = false;
  final defaultPinTheme = PinTheme(
    width: 62,
    height: 70,
    textStyle: const TextStyle(
        fontSize: 48,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w300),
    decoration: BoxDecoration(
      color: AppColors.glassFillLight,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      border: Border.all(color: AppColors.glassBorder, width: 1),
    ),
  );

  @override
  void initState() {
    super.initState();
    pinController = TextEditingController();
    focusNode = FocusNode();
    passwordController = TextEditingController();
    confirmController = TextEditingController();
  }

  @override
  void dispose() {
    emailController.dispose();
    pinController.dispose();
    focusNode.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  onContinue() async {
    setState(() {
      isUploading = true;
    });
    try {
      if (step == 0) {
        if (emailController.text.isEmpty ||
            !AppHelper.isValidEmail(email: emailController.text.trim())) {
          AppHelper.showAlert(context: context, content: 'Enter valid email');
          return;
        }
        try {
          await AuthService.sendVerificationEmail(emailController.text);
          setState(() {
            step++;
          });
        } catch (e) {
          if (mounted) {
            AppHelper.showAlert(
                context: context, content: 'Failed to send verification code');
          }
        }
      } else if (step == 1) {
        try {
          if (await AuthService.verifyCode(
              pinController.text, emailController.text)) {
            setState(() {
              step++;
            });
          } else {
            if (mounted) {
              AppHelper.showAlert(
                  context: context, content: 'Wrong Verification Code');
            }
          }
        } catch (e) {
          if (mounted) {
            AppHelper.showAlert(context: context, content: 'Failed to verify');
          }
        }
      } else {
        if (!AppConstants.passwordRegex.hasMatch(passwordController.text)) {
          AppHelper.showAlert(
              context: context,
              content:
                  "Password must be at least 8 characters long and include at least one uppercase letter, one lowercase letter, and one number.");
        } else if (passwordController.text != confirmController.text) {
          AppHelper.showAlert(
              context: context, content: "Password does not match");
        } else {
          try {
            await AuthService.updatePassword(passwordController.text,
                emailController.text, pinController.text);
            if (mounted) context.go('/login');
          } catch (e) {
            if (mounted) {
              AppHelper.showAlert(
                  context: context, content: "Failed to update password");
            }
          }
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          isUploading = false;
        });
      }
    }
  }
}
