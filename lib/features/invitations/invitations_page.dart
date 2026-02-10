import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/features/invitations/invitation_card.dart';

class InvitationsPage extends StatefulWidget {
  const InvitationsPage({super.key});

  @override
  _InvitationsPageState createState() => _InvitationsPageState();
}

class _InvitationsPageState extends State<InvitationsPage> {
  int _selectedSegment = 0;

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
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Row(
                children: [
                  _buildTab('Received', 0),
                  _buildTab('Accepted', 1),
                ],
              ),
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
                return InvitationCard(
                  event: data['event'] as Map<String, dynamic>,
                  status: data['attending_status'] as String? ?? 'Pending',
                );
              },
              separatorBuilder: (context, index) =>
                  const SizedBox(height: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String label, int index) {
    final isSelected = _selectedSegment == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedSegment = index),
        child: AnimatedContainer(
          duration: AppDurations.fast,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.xs),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
