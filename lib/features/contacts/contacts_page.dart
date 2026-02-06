import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/user_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/contacts/contact_item.dart';
import 'package:iconly/iconly.dart';

enum ContactListType {
  contacts,
  requestsReceived,
  requestsSent,
}

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  final String currentUserId = AuthService.me!.uid;

  int selectedTab = 0;

  late final Query<Map<String, dynamic>> contactsQuery;
  late final Query<Map<String, dynamic>> requestsReceivedQuery;
  late final Query<Map<String, dynamic>> requestsSentQuery;

  @override
  void initState() {
    super.initState();

    contactsQuery = FirebaseFirestore.instance
        .collection('users')
        .doc(currentUserId)
        .collection('contacts');

    requestsReceivedQuery = FirebaseFirestore.instance
        .collection('contact_requests')
        .where('to_id', isEqualTo: currentUserId)
        .orderBy('created_at', descending: true);

    requestsSentQuery = FirebaseFirestore.instance
        .collection('contact_requests')
        .where('from_id', isEqualTo: currentUserId)
        .orderBy('created_at', descending: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Contacts',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        actions: [
          IconButton(
            onPressed: () {
              context.push('/users');
            },
            icon: const Icon(IconlyLight.add_user,
                color: AppColors.textPrimary),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
          children: [
            // Tab bar
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Row(
                children: [
                  _buildTab('Contacts', 0),
                  _buildTab('Received', 1),
                  _buildTab('Sent', 2),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: IndexedStack(
                index: selectedTab,
                children: [
                  ContactList(
                    query: contactsQuery,
                    type: ContactListType.contacts,
                  ),
                  ContactList(
                    query: requestsReceivedQuery,
                    type: ContactListType.requestsReceived,
                  ),
                  ContactList(
                    query: requestsSentQuery,
                    type: ContactListType.requestsSent,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(String label, int index) {
    final isSelected = selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedTab = index),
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
              color:
                  isSelected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// CONTACT LIST
/// ---------------------------------------------------------------------------
class ContactList extends StatelessWidget {
  final Query<Map<String, dynamic>> query;
  final ContactListType type;

  const ContactList({
    super.key,
    required this.query,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    return FirestoreListView<Map<String, dynamic>>(
      query: query,
      padding: const EdgeInsets.only(top: 4),
      itemBuilder: (context, snapshot) {
        final Map<String, dynamic> data = snapshot.data();

        late String firstName;
        late String lastName;
        late String avatarUrl;
        late String userId;

        switch (type) {
          case ContactListType.contacts:
            final user = data['user'] as Map<String, dynamic>;
            firstName = user['first_name'] ?? '';
            lastName = user['last_name'] ?? '';
            avatarUrl = user['avatar_url'] ?? '';
            userId = user['id'];
            break;

          case ContactListType.requestsReceived:
            firstName = data['from_first_name'] ?? '';
            lastName = data['from_last_name'] ?? '';
            avatarUrl = data['from_avatar_url'] ?? '';
            userId = data['from_id'] ?? '';
            break;

          case ContactListType.requestsSent:
            firstName = data['to_first_name'] ?? '';
            lastName = data['to_last_name'] ?? '';
            avatarUrl = data['to_avatar_url'] ?? '';
            userId = data['to_id'] ?? '';
            break;
        }

        return ContactItem(
          avatarUrl: avatarUrl,
          firstName: firstName,
          lastName: lastName,
          trailing: type == ContactListType.requestsReceived
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildActionChip(
                      label: 'Accept',
                      color: AppColors.success,
                      onTap: () async {
                        AppHelper.setShowLoading(true);
                        try {
                          await UserService.processContactRequest(
                            snapshot.id,
                            true,
                          );
                        } catch (_) {
                          AppHelper.showAlert(
                            context: context,
                            content: 'Failed to accept request',
                          );
                        } finally {
                          AppHelper.setShowLoading(false);
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildActionChip(
                      label: 'Decline',
                      color: AppColors.error,
                      onTap: () async {
                        AppHelper.setShowLoading(true);
                        try {
                          await UserService.processContactRequest(
                            snapshot.id,
                            false,
                          );
                        } catch (_) {
                          AppHelper.showAlert(
                            context: context,
                            content: 'Failed to decline request',
                          );
                        } finally {
                          AppHelper.setShowLoading(false);
                        }
                      },
                    ),
                  ],
                )
              : null,
        );
      },
      emptyBuilder: (_) => Center(
        child: Text(
          switch (type) {
            ContactListType.contacts => 'No Contacts',
            ContactListType.requestsReceived => 'No Requests Received',
            ContactListType.requestsSent => 'No Requests Sent',
          },
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildActionChip({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.xs),
          border: Border.all(color: color),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ),
    );
  }
}
