import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/core/services/auth_service.dart';

class RightMenuPage extends StatefulWidget {
  const RightMenuPage({super.key});

  @override
  _RightMenuPageState createState() => _RightMenuPageState();
}

class _RightMenuPageState extends State<RightMenuPage> {
  late final Stream<DocumentSnapshot> _userStream;

  @override
  void initState() {
    super.initState();
    _userStream = FirebaseFirestore.instance
        .collection('users')
        .doc(AuthService.me!.uid)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: const GlassAppBar(title: "Settings"),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User Header – uses StreamBuilder for live data
                  StreamBuilder<DocumentSnapshot>(
                    stream: _userStream,
                    builder: (context, snapshot) {
                      final data = snapshot.data?.data()
                          as Map<String, dynamic>?;
                      final avatarUrl =
                          data?['avatar_url'] as String? ?? '';
                      final firstName =
                          data?['first_name'] as String? ?? '';
                      final lastName =
                          data?['last_name'] as String? ?? '';
                      final profileCompleted =
                          (data?['profile_completed'] ?? false) == true;
                      final isVendor =
                          (data?['is_vendor'] ?? false) == true;

                      return Column(
                        children: [
                          Container(
                            padding: AppSpacing.cardPadding,
                            decoration: BoxDecoration(
                              color: AppColors.glassFillLight,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.card),
                              border: Border.all(
                                color: AppColors.glassBorder,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                AvatarWidget(
                                  avatarUrl: avatarUrl,
                                  name: profileCompleted
                                      ? firstName
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        profileCompleted
                                            ? '$firstName $lastName'
                                            : 'Complete your profile',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                          height: 1.25,
                                          color: AppColors.textPrimary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      GestureDetector(
                                        onTap: () => context
                                            .pushReplacement('/my_profile'),
                                        child: const Text(
                                          'Open Profile',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w400,
                                            height: 1.8,
                                            color: AppColors.primary,
                                            decoration:
                                                TextDecoration.underline,
                                            decorationColor: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isVendor) ...[
                                  const SizedBox(width: 10),
                                  GestureDetector(
                                    onTap: () => context.push('/marketplace/vendor/dashboard'),
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(AppRadii.sm),
                                      ),
                                      child: const Icon(Icons.storefront_rounded,
                                          size: 20, color: AppColors.primary),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (isVendor)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.verified_rounded,
                                      size: 16, color: AppColors.primary),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Vendor Verification Complete',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 32),

                  // Menu Sections
                  Column(
                    spacing: 28,
                    children: [
                      _buildSection(
                        title: "MY ACCOUNT",
                        items: [
                          _buildMenuItem(
                            Icons.wallet,
                            'Billing',
                            '/billing',
                          ),
                          _buildMenuItem(
                            IconlyLight.wallet,
                            'Transactions',
                            '/transactions',
                          ),
                        ],
                      ),
                      _buildSection(
                        title: "EVENTS",
                        items: [
                          _buildMenuItem(
                            IconlyLight.send,
                            'Invitations',
                            '/invitations',
                          ),
                          _buildMenuItem(
                            IconlyLight.user_1,
                            'Contacts',
                            '/contacts',
                          ),
                        ],
                      ),
                      _buildSection(
                        title: "SOCIAL",
                        items: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildMenuItem(
                                  IconlyLight.notification,
                                  'Notifications',
                                  '/notifications',
                                ),
                              ),
                              ValueListenableBuilder(
                                valueListenable: AppHelper.notificationCount,
                                builder: (context, value, child) {
                                  return value == 0
                                      ? const SizedBox.shrink()
                                      : Container(
                                          width: 22,
                                          height: 22,
                                          alignment: Alignment.center,
                                          decoration: const BoxDecoration(
                                            color: AppColors.badge,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            value.toString(),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w400,
                                              color: AppColors.textOnPrimary,
                                            ),
                                          ),
                                        );
                                },
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: _buildMenuItem(
                                  IconlyLight.chat,
                                  'Messages',
                                  '/chats',
                                ),
                              ),
                              ValueListenableBuilder(
                                valueListenable: AppHelper.unreadCount,
                                builder: (context, value, child) {
                                  return value == 0
                                      ? const SizedBox.shrink()
                                      : Container(
                                          width: 22,
                                          height: 22,
                                          alignment: Alignment.center,
                                          decoration: const BoxDecoration(
                                            color: AppColors.badge,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            value.toString(),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w400,
                                              color: AppColors.textOnPrimary,
                                            ),
                                          ),
                                        );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Divider
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Container(
                      height: 1,
                      width: double.infinity,
                      color: AppColors.divider,
                    ),
                  ),

                  // Sign out
                  _buildMenuItem(IconlyLight.logout, 'Sign out', '/login'),
                ],
              ),
            ),
          ),
        ),
    );
  }

  Widget _buildSection({required String title, required List<Widget> items}) {
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.glassFillLight,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(
          color: AppColors.glassBorder,
          width: 1,
        ),
      ),
      child: Column(
        spacing: 4,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          ...items,
        ],
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String text, route) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      child: GestureDetector(
        onTap: () async {
          if (route == '/login') {
            AuthService.signOut();
            context.go('/login');
          } else {
            context.pushReplacement(route);
          }
        },
        child: Row(
          children: [
            Icon(icon, color: AppColors.icon),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  height: 1.25,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
