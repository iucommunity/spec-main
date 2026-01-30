import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/helpers/reown_helper.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/firebase_service.dart';
import 'package:spectraven/features/billing/usdc_balance_widget.dart';
import 'package:reown_appkit/reown_appkit.dart';

class BillingPage extends StatelessWidget {
  const BillingPage({super.key});
  final double balance = 0;
  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          middle: Text("Wallet & Account"),
        ),
        child: SafeArea(
            child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 24,
            children: [
              // USDC Balance Section
              _buildSection(
                title: "USDC Balance",
                description: "Your cryptocurrency wallet balance",
                child: Card.outlined(
                  color: ColorConstants.backgroundColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 5,
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Available Balance",
                          style: TextStyles.textSmall.copyWith(
                            color: ColorConstants.hint,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const USDCBalanceWidget(),
                      ],
                    ),
                  ),
                ),
              ),

              // Wallet Connection Section
              _buildSection(
                title: "Web3 Wallet",
                description: "Connect your wallet to manage USDC",
                child: Card.outlined(
                  color: ColorConstants.backgroundColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 5,
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      spacing: 12,
                      children: [
                        _buildActionRow(
                          icon: IconlyLight.wallet,
                          title: "Connect Wallet",
                          description: "Link your Web3 wallet",
                          child: AppKitModalConnectButton(
                              appKit: ReownHelper().appKitModal),
                        ),
                        Divider(
                          color: ColorConstants.inputBorder,
                          height: 1,
                        ),
                        AppKitModalAccountButton(
                              appKitModal: ReownHelper().appKitModal),
                        // _buildActionRow(
                        //   icon: IconlyLight.profile,
                        //   title: "Wallet Account",
                        //   description: "View wallet details",
                        //   child: 
                        // ),
                      ],
                    ),
                  ),
                ),
              ),

              // Stripe Account Section
              _buildSection(
                title: "Stripe Account",
                description: "Manage your payment processing account",
                child: Card.outlined(
                  color: ColorConstants.backgroundColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 5,
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 16,
                      children: [
                        Row(
                          children: [
                            Icon(
                              IconlyLight.wallet,
                              color: ColorConstants.primaryBlue,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Stripe Account",
                                    style: TextStyles.textBold.copyWith(
                                      color: ColorConstants.typo,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Manage payments and payouts",
                                    style: TextStyles.textSmall.copyWith(
                                      color: ColorConstants.hint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: ActionButton(
                            onPressed: () async {
                              AppHelper.setShowLoading(true);

                              final hasAccount =
                                  await FirebaseService.checkAccountCreated();

                              AppHelper.setShowLoading(false);

                              if (!hasAccount) {
                                final action = await AppHelper.showAlert(
                                  context: context,
                                  content:
                                      "You don't have a connected Stripe account. Do you want to create one now?",
                                  barrierDismissible: false,
                                );

                                if (action == "OK") {
                                  AppHelper.showAccountOnboardingPage(context);
                                }

                                return;
                              }

                              AppHelper.showAccountPage(context);
                            },
                            buttonText: "View Stripe Account",
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        )));
  }

  Widget _buildSection({
    required String title,
    required String description,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              title,
              style: TextStyles.h4.copyWith(
                color: ColorConstants.typo,
              ),
            ),
            Text(
              description,
              style: TextStyles.textSmall.copyWith(
                color: ColorConstants.hint,
              ),
            ),
          ],
        ),
        child,
      ],
    );
  }

  Widget _buildActionRow({
    required IconData icon,
    required String title,
    required String description,
    required Widget child,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          color: ColorConstants.primaryBlue,
          size: 24,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyles.textBold.copyWith(
                  color: ColorConstants.typo,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyles.textSmall.copyWith(
                  color: ColorConstants.hint,
                ),
              ),
            ],
          ),
        ),
        child,
      ],
    );
  }
}
