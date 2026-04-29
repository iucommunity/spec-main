import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/helpers/reown_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/core/services/firebase_service.dart';
import 'package:spectraven/features/billing/usdc_balance_widget.dart';
import 'package:reown_appkit/reown_appkit.dart';

class BillingPage extends StatefulWidget {
  const BillingPage({super.key});

  @override
  State<BillingPage> createState() => _BillingPageState();
}

class _BillingPageState extends State<BillingPage> {
  // ✅ FIX #30: Use Firestore stream to react in real-time to webhook updates
  // When user finishes Stripe onboarding, the StripeConnectWebhook updates
  // `onboarding_finished` on the user doc, and this stream emits the new value
  // immediately - no need to close/reopen page or poll manually.
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _userStream;

  @override
  void initState() {
    super.initState();
    _userStream = FirebaseService.userCollection
        .doc(AuthService.me!.uid)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: AppBar(
          title: const Text("Wallet & Account",
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
          actions: [
            IconButton(
                onPressed: () => context.push('/transactions'),
                icon: const Icon(IconlyLight.paper, color: AppColors.icon))
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 24,
            children: [
              // USDC Balance Section
              _buildSection(
                title: "USDC Balance",
                description: "Your cryptocurrency wallet balance",
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  padding: const EdgeInsets.all(24),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Available Balance",
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                      SizedBox(height: 8),
                      USDCBalanceWidget(),
                    ],
                  ),
                ),
              ),

              // Wallet Connection Section
              _buildSection(
                title: "Web3 Wallet",
                description: "Connect your wallet to manage USDC",
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  padding: const EdgeInsets.all(16),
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
                      const Divider(
                        color: AppColors.glassBorder,
                        height: 1,
                      ),
                      AppKitModalAccountButton(
                          appKitModal: ReownHelper().appKitModal),
                    ],
                  ),
                ),
              ),

              // Stripe Account Section
              _buildSection(
                title: "Stripe Account",
                description: "Manage your payment processing account",
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 16,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            IconlyLight.wallet,
                            color: AppColors.primary,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Stripe Account",
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  "Manage payments and payouts",
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      // ✅ FIX #30: StreamBuilder updates the button label in real-time
                      // when the StripeConnectWebhook flips `onboarding_finished` to true.
                      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                        stream: _userStream,
                        builder: (context, snapshot) {
                          final hasStripeAccount = snapshot.hasData &&
                              snapshot.data!.exists &&
                              (snapshot.data!.data()?['onboarding_finished'] ?? false) == true;

                          return GestureDetector(
                            onTap: () async {
                              if (!hasStripeAccount) {
                                final action = await AppHelper.showAlert(
                                  context: context,
                                  content:
                                      "You don't have a connected Stripe account. Do you want to create one now?",
                                  barrierDismissible: false,
                                );

                                if (action == "OK" && context.mounted) {
                                  // Await onboarding so user actually completes it
                                  // before the next action can happen. The stream
                                  // above will auto-refresh the button label.
                                  await AppHelper.showAccountOnboardingPage(context);
                                }
                                return;
                              }

                              AppHelper.showAccountPage(context);
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                gradient: AppGradients.primary,
                                borderRadius: BorderRadius.circular(AppRadii.md),
                                boxShadow: AppEffects.glowShadow,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(IconlyLight.wallet, color: Colors.white, size: 20),
                                  const SizedBox(width: 10),
                                  Text(
                                    hasStripeAccount ? 'View Stripe Account' : 'Connect Stripe Account',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ));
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
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              description,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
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
          color: AppColors.primary,
          size: 24,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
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
