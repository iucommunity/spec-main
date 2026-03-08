import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MyProfilePage extends StatefulWidget {
  const MyProfilePage({super.key});
  @override
  MyProfilePageState createState() => MyProfilePageState();
}

class MyProfilePageState extends State<MyProfilePage> {
  late Stream userSnapshot;
  late Future<AggregateQuerySnapshot> eventsThisMonth;
  late Future<AggregateQuerySnapshot> rating;
  late Future<AggregateQuerySnapshot> totalAttendees;
  @override
  void initState() {
    super.initState();
    userSnapshot = FirebaseFirestore.instance
        .collection('users')
        .doc(AuthService.me!.uid)
        .snapshots();
    final now = DateTime.now();
    final firstDayOfMonth = now.copyWith(day: 1, hour: 0, minute: 0, second: 0);
    final firstDayOfNextMonth = now.month < 12
        ? DateTime(now.year, now.month + 1, 1)
        : DateTime(now.year + 1, 1, 1);
    eventsThisMonth = FirebaseFirestore.instance
        .collection('events')
        .where(Filter.and(
            Filter('start', isGreaterThanOrEqualTo: firstDayOfMonth),
            Filter('end', isLessThan: firstDayOfNextMonth),
            Filter('user_id', isEqualTo: AuthService.me?.uid)))
        .count()
        .get();
    totalAttendees = FirebaseFirestore.instance
        .collection('events')
        .where(Filter.and(Filter('user_id', isEqualTo: AuthService.me?.uid),
            Filter('visibility', isEqualTo: 'private')))
        .aggregate(sum('total_attendees'))
        .get();
    rating = FirebaseFirestore.instance
        .collection('events')
        .where('user_id', isEqualTo: AuthService.me?.uid)
        .aggregate(average('rating'))
        .get();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.background),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: GlassAppBar(
          title: "My Profile",
          actions: [
            IconButton(
              onPressed: () {
                context.push('/my_profile/edit');
              },
              icon: const Icon(
                IconlyLight.edit,
                size: 24,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: StreamBuilder(
            stream: userSnapshot,
            builder: (BuildContext context, AsyncSnapshot snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingOverlay();
              }
              if (snapshot.hasError || !snapshot.hasData) {
                return const NoDataWidget();
              }
              Map<String, dynamic> userData =
                  snapshot.data!.data() as Map<String, dynamic>;
              final bool profileCompleted =
                  (userData['profile_completed'] ?? false) == true;

              if (!profileCompleted) {
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 40),
                        Text(
                          "You haven't completed your profile yet.",
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Please finish setting up your profile to continue.',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 32),
                        ActionButton(
                          buttonText: 'Continue',
                          onPressed: () {
                            context.push('/profile_complete');
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  spacing: 24,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildUserInfo(userData),
                    _buildEventStatistics(),
                    Center(
                      child: GestureDetector(
                        onTap: () {
                          context
                              .push('/browse_profile/${AuthService.me!.uid}');
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            gradient: AppGradients.primary,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            boxShadow: AppEffects.glowShadow,
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(IconlyLight.show,
                                  size: 20, color: Colors.white),
                              SizedBox(width: 10),
                              Text(
                                'View Public Profile',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildUserInfo(Map<String, dynamic> data) {
    String getEmailPrefix(String? email) {
      if (email == null || email.isEmpty) return '';
      final regEx = RegExp(r'(.+?)@');
      final match = regEx.firstMatch(email);
      return match?.group(1) ?? '';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AvatarWidget(
            avatarUrl: data['avatar_url'],
            name: data['first_name'],
            radius: 80),
        const SizedBox(height: 24),
        Text(
          (data['first_name'] ?? getEmailPrefix(data['email'])) +
              ' ' +
              (data['last_name'] ?? ''),
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Column(
          spacing: 8,
          children: [
            _buildInfoRow(IconlyLight.message, data['email'] ?? ''),
            _buildInfoRow(IconlyLight.call, data['phone_number'] ?? ''),
            if (data['full_address'] != null && data['full_address'] != '')
              _buildInfoRow(IconlyLight.location, data['full_address'] ?? ''),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildEventStatistics() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          "Event Statistics",
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        Column(
          spacing: 12,
          children: [
            _buildStatItem(
              'Total Attendees',
              FutureBuilder(
                future: totalAttendees,
                builder: (context, snapshot) {
                  return Text(
                    snapshot.hasData
                        ? NumberFormat('#,###').format(
                            (snapshot.data!.getSum('total_attendees') ?? 0).toInt())
                        : '-',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textPrimary,
                    ),
                  );
                },
              ),
            ),
            _buildStatItem(
              'Average Rating',
              FutureBuilder(
                future: rating,
                builder: (context, snapshot) {
                  return Text(
                    snapshot.hasData
                        ? snapshot.data!
                                .getAverage('rating')
                                ?.toStringAsFixed(1) ??
                            '0'
                        : '-',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textPrimary,
                    ),
                  );
                },
              ),
            ),
            _buildStatItem(
              'Events This Month',
              FutureBuilder(
                future: eventsThisMonth,
                builder: (context, snapshot) {
                  return Text(
                    snapshot.hasData ? snapshot.data!.count.toString() : '-',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textPrimary,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.glassFillLight,
        border: Border.all(color: AppColors.glassBorder),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 16),
          Flexible(child: child),
        ],
      ),
    );
  }
}
