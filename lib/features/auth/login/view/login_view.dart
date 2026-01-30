import 'package:flutter/cupertino.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/features/auth/login/widget/sso_buttons.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/features/auth/login/widget/push_to_register_button.dart';
import 'package:iconly/iconly.dart';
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
        child: CupertinoPageScaffold(
          // backgroundColor: const Color(0xFF161616),
          child: Center(
            child: SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    // const TitleWidget(),
                    const SizedBox(height: 20),
                    Column(
                      children: [
                        MyInput(
                            label: 'EMAIL',
                            controller: _emailTextEditingController,
                            prefixIcon: Icon(
                              IconlyLight.message,
                              color: ColorConstants.icon,
                            ),
                            keyboardType: TextInputType.emailAddress),
                        const SizedBox(height: 12),
                        MyInput(
                            label: 'PASSWORD',
                            controller: _passwordTextEditingController,
                            prefixIcon: Icon(
                              IconlyLight.lock,
                              color: ColorConstants.icon,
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
                                  color: ColorConstants.icon,
                                )),
                            obscureText: !showPassword),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.topRight,
                          child: CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () {
                              context.push('/forgot_password');
                            },
                            child: Text('Forgot your password?',
                                style: TextStyles.s14w400
                                    .copyWith(color: ColorConstants.typo)),
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 21),
                    SizedBox(
                        width: double.infinity,
                        child: MyButton(
                            buttonText: "SIGN IN",
                            isDoingAction: isUploading,
                            onPressed: onLogin)),
                    const SizedBox(height: 21),
                    Text('OR',
                        style: TextStyles.button
                            .copyWith(color: Color(0xFF9D9898))),
                    const SizedBox(height: 21),
                    const SSOButtons(),
                    const SizedBox(height: 21),
                    const PushToRegisterButton()
                  ],
                )),
          ),
        ));
  }
}
