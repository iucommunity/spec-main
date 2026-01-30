import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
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
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Invitations'),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<int>(
                  groupValue: _selectedSegment,
                  onValueChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedSegment = value;
                      });
                    }
                  },
                  children: const {
                    0: Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('Received'),
                    ),
                    1: Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('Accepted'),
                    ),
                  },
                ),
              ),
            ),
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
                separatorBuilder: (context, index) => const SizedBox(height: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
