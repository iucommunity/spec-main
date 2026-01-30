import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';

class RightMenuPage extends StatefulWidget {
  const RightMenuPage({super.key});

  @override
  _RightMenuPageState createState() => _RightMenuPageState();
}

class _RightMenuPageState extends State<RightMenuPage> {
  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User Header
                Row(
                  children: [
                    AvatarWidget(
                        avatarUrl: AuthService.meDetail!.avatarUrl,
                        name: AuthService.meDetail!.firstName),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            '${AuthService.meDetail!.firstName} ${AuthService.meDetail!.lastName}',
                            style: TextStyles.text),
                        GestureDetector(
                          onTap: () => context.pushReplacement('/my_profile'),
                          child: Text(
                            'Open Profile',
                            style: TextStyles.textSmall.copyWith(
                              height: 1.8,
                              color: ColorConstants.primaryBlue,
                              decoration: TextDecoration.underline,
                              decorationColor: ColorConstants.primaryBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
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
                          IconlyLight.ticket,
                          'Tickets',
                          '/tickets',
                        ),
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
                                        decoration: BoxDecoration(
                                          color: ColorConstants.primaryBlue,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          value.toString(),
                                          style: TextStyles.textSmall.copyWith(
                                            color: ColorConstants.white,
                                            fontSize: 12,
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
                                        decoration: BoxDecoration(
                                          color: ColorConstants.primaryBlue,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          value.toString(),
                                          style: TextStyles.textSmall.copyWith(
                                            color: ColorConstants.white,
                                            fontSize: 12,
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
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          ColorConstants.primaryBlue.withAlpha(200),
                          ColorConstants.primaryBlue,
                          ColorConstants.primaryBlue.withAlpha(200),
                          Colors.transparent,
                        ],
                      ),
                    ),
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
    return Column(
      spacing: 4,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyles.s14w400),
        ...items,
      ],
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
            Icon(icon),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text, style: TextStyles.text),
            ),
          ],
        ),
      ),
    );
  }
}
