import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';

import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/material.dart';

class ViewTickets extends StatefulWidget {
  const ViewTickets({super.key});

  @override
  _ViewTicketsState createState() => _ViewTicketsState();
}

class _ViewTicketsState extends State<ViewTickets> {
  final query = FirebaseFirestore.instance
      .collection('users')
      .doc(AuthService.me!.uid)
      .collection('tickets')
      .where('user_id', isEqualTo: AuthService.me!.uid)
      .orderBy('created_at', descending: true);

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          middle: Text("Tickets"),
        ),
        child: SafeArea(
            child: FirestoreListView.separated(
                query: query,
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                shrinkWrap: true,
                loadingBuilder: (context) => const LoadingOverlay(),
                errorBuilder: (context, obj, trace) => const NoDataWidget(
                      text: "Error getting tickets",
                    ),
                emptyBuilder: (context) =>
                    const NoDataWidget(text: 'No Tickets'),
                itemBuilder: (context, snapshot) {
                  final ticket = snapshot.data();
                  return GestureDetector(
                      onTap: () {
                        context.push('/tickets/${snapshot.id}');
                      },
                      child: Card.outlined(
                        margin: EdgeInsets.zero,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 3,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            spacing: 18,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: CachedNetworkImage(
                                  imageUrl: ticket['event']['image_url'] ?? '',
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.error_outline),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  spacing: 4,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      ticket['event']['name'],
                                      style: TextStyles.h3,
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      spacing: 6,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          IconlyLight.calendar,
                                          size: 16,
                                          color: ColorConstants.hint,
                                        ),
                                        Expanded(
                                          child: Text(
                                            AppHelper.formatDateTime(
                                              ticket['event']['start'].toDate(),
                                            ),
                                            style:
                                                TextStyles.labelSmall.copyWith(
                                              color: ColorConstants.hint,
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
                                        Icon(
                                          IconlyLight.location,
                                          size: 16,
                                          color: ColorConstants.hint,
                                        ),
                                        Expanded(
                                          child: Text(
                                            ticket['event']['venue_title'] == ''
                                                ? 'Not Set'
                                                : ticket['event']
                                                    ['venue_title'],
                                            style:
                                                TextStyles.labelSmall.copyWith(
                                              color: ColorConstants.hint,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ));
                },
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12))));
  }
}
