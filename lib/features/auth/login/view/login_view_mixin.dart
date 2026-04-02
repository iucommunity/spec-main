part of "login_view.dart";

mixin LoginViewMixin on State<LoginView> {
  late TextEditingController _emailTextEditingController;
  late TextEditingController _passwordTextEditingController;
  bool isUploading = false;
  bool showPassword = false;
  @override
  void initState() {
    super.initState();
    _emailTextEditingController = TextEditingController();
    _passwordTextEditingController = TextEditingController();
  }

  @override
  void dispose() {
    super.dispose();
    _emailTextEditingController.dispose();
    _passwordTextEditingController.dispose();
  }

  onLogin() async {
    setState(() {
      isUploading = true;
    });
    try {
      User user = await AuthService.signInWithEmailPassword(
          _emailTextEditingController.text,
          _passwordTextEditingController.text);
      if (!user.emailVerified && mounted) {
        context
            .push('/verify', extra: {'user_id': user.uid, 'email': user.email});
      } else {
        if (mounted) {
          final route = await AuthService.getPostLoginRoute();
          PushNotificationService.instance.saveToken();
          if (mounted) context.go(route);
        }
      }
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
            context: context,
            title: "Login Error",
            content:
                "Your credentials are incorrect. Please enter your email and password again.");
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
