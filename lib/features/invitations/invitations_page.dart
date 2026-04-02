import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/segmented_tabs.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:spectraven/features/invitations/invitation_card.dart';

class InvitationsPage extends StatefulWidget {
  final int initialTab;
  const InvitationsPage({super.key, this.initialTab = 0});

  @override
  _InvitationsPageState createState() => _InvitationsPageState();
}

class _InvitationsPageState extends State<InvitationsPage> {
  final _anim = ListAnimationTracker();
  late int _selectedSegment = widget.initialTab;

  final receivedQuery = FirebaseFirestore.instance
      .collectionGroup('invitations')
      .where('contact_id', isEqualTo: AuthService.me!.uid)
      .where('attending_status', isEqualTo: 'Pending')
      .orderBy('created_at', descending: true);

  final acceptedQuery = FirebaseFirestore.instance
      .collectionGroup('invitations')
      .where('contact_id', isEqualTo: AuthService.me!.uid)
      .where('attending_status', isEqualTo: 'Attending')
      .orderBy('event.start');

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        title: const Text('Invitations',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: SegmentedTabs(
              tabs: const ['Received', 'Accepted'],
              currentIndex: _selectedSegment,
              onTabSelected: (index) => setState(() => _selectedSegment = index),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: FirestoreListView.separated(
              query: _selectedSegment == 0 ? receivedQuery : acceptedQuery,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              loadingBuilder: (context) => const LoadingOverlay(),
              errorBuilder: (context, obj, trace) => const NoDataWidget(
                text: 'No Invitations',
              ),
              emptyBuilder: (context) => const NoDataWidget(
                text: 'No Invitations',
              ),
              itemBuilder: (context, snapshot) {
                final data = snapshot.data();
                return _anim.wrap(InvitationCard(
                  event: data['event'] as Map<String, dynamic>,
                  status: data['attending_status'] as String? ?? 'Pending',
                  invitedBy: data['invited_by'] as String? ?? '',
                ));
              },
              separatorBuilder: (context, index) =>
                  const SizedBox(height: 12),
            ),
          ),
        ],
      ),
    );
  }

}
