part of "verify_view.dart";

mixin VerifyViewMixin on State<VerifyView> {
  late final TextEditingController pinController;
  late final FocusNode focusNode;
  bool isUploading = false;

  final _defaultPinTheme = PinTheme(
    width: 50,
    height: 56,
    textStyle: const TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    decoration: BoxDecoration(
      color: AppColors.glassFill,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      border: Border.all(color: AppColors.glassBorder, width: 1.5),
    ),
  );

  @override
  void initState() {
    super.initState();
    pinController = TextEditingController();
    focusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sendInitialCode());
  }

  Future<void> _sendInitialCode() async {
    try {
      await AuthService.sendVerificationEmail(widget.email);
    } catch (e) {
      debugPrint('Verify error: $e');
    }
  }

  @override
  void dispose() {
    pinController.dispose();
    focusNode.dispose();
    super.dispose();
  }

  onResend() async {
    AppHelper.setShowLoading(true);
    try {
      await AuthService.sendVerificationEmail(widget.email);
      AppHelper.showAlert(
          context: context, content: "Successfully sent verification code");
    } catch (e) {
      debugPrint('Verify error: $e');
      AppHelper.showAlert(
          context: context, content: "Failed to send verification code");
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  onVerify() async {
    setState(() {
      isUploading = true;
    });

    AppHelper.setShowLoading(true);
    try {
      if (await AuthService.verifyCode(pinController.text, widget.email)) {
        // Refresh the local auth token so downstream Cloud Functions
        // see the updated emailVerified claim.
        await AuthService.me?.reload();
        await AuthService.me?.getIdToken(true);
        PushNotificationService.instance.saveToken();
        final route = await AuthService.getPostLoginRoute();
        if (mounted) context.go(route);
      } else {
        AppHelper.showAlert(context: context, content: 'Verification failed');
      }
    } catch (e) {
      debugPrint('Verify error: $e');
      AppHelper.showAlert(context: context, content: 'Verification failed');
    } finally {
      AppHelper.setShowLoading(false);
      setState(() {
        isUploading = false;
      });
    }
  }
}
