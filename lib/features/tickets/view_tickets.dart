import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/core/services/auth_service.dart';

import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/material.dart';

class ViewTickets extends StatefulWidget {
  const ViewTickets({super.key});

  @override
  _ViewTicketsState createState() => _ViewTicketsState();
}

class _ViewTicketsState extends State<ViewTickets> {
  final _anim = ListAnimationTracker();

  Query<Map<String, dynamic>> get query {
    final uid = AuthService.me?.uid;
    if (uid == null) {
      throw Exception('User not authenticated');
    }
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tickets')
        .where('user_id', isEqualTo: uid)
        .orderBy('created_at', descending: true);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: AppBar(
          title: const Text("Tickets",
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
        ),
        body: FirestoreListView.separated(
            query: query,
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            shrinkWrap: true,
            loadingBuilder: (context) => const LoadingOverlay(),
            errorBuilder: (context, obj, trace) => const NoDataWidget(
                  text: "Error getting tickets",
                ),
            emptyBuilder: (context) =>
                const NoDataWidget(text: 'No Tickets'),
            itemBuilder: (context, snapshot) {
              final ticket = snapshot.data();
              final event = ticket['event'] as Map<String, dynamic>? ?? {};
              final imageUrl = event['image_url'] as String? ?? '';
              return _anim.wrap(GestureDetector(
                  onTap: () {
                    context.push('/tickets/${snapshot.id}');
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.glassFill,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      spacing: 16,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadii.sm),
                          child: imageUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: imageUrl,
                                  width: 80,
                                  height: 80,
                                  memCacheHeight: 160,
                                  memCacheWidth: 160,
                                  fit: BoxFit.cover,
                                  errorWidget: (context, url, error) =>
                                      Container(
                                        width: 80,
                                        height: 80,
                                        color: AppColors.surface,
                                        child: const Icon(IconlyLight.image,
                                            color: AppColors.textMuted),
                                      ),
                                )
                              : Container(
                                  width: 80,
                                  height: 80,
                                  color: AppColors.surface,
                                  child: const Icon(IconlyLight.image,
                                      color: AppColors.textMuted),
                                ),
                        ),
                        Expanded(
                          child: Column(
                            spacing: 6,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                event['name'] as String? ?? 'Event',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Row(
                                spacing: 6,
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    IconlyLight.calendar,
                                    size: 16,
                                    color: AppColors.textMuted,
                                  ),
                                  Expanded(
                                    child: Text(
                                      event['start'] != null
                                          ? AppHelper.formatDateTime(
                                              (event['start'] as Timestamp).toDate(),
                                            )
                                          : '',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                spacing: 6,
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    IconlyLight.location,
                                    size: 16,
                                    color: AppColors.textMuted,
                                  ),
                                  Expanded(
                                    child: Text(
                                      (event['venue_title'] as String?)?.isNotEmpty == true
                                          ? event['venue_title']
                                          : 'Not Set',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Icon(IconlyLight.arrow_right_2,
                            color: AppColors.textMuted, size: 18),
                      ],
                    ),
                  )));
            },
            separatorBuilder: (context, index) =>
                const SizedBox(height: 12)));
  }
}
