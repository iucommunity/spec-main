import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/user_service.dart';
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
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text('Contacts'),
        trailing: IconButton(
            onPressed: () {
              context.push('/users');
            },
            icon: Icon(IconlyLight.add_user)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: Column(
            children: [
              CupertinoSlidingSegmentedControl<int>(
                groupValue: selectedTab,
                onValueChanged: (value) {
                  if (value != null) {
                    setState(() => selectedTab = value);
                  }
                },
                backgroundColor: const Color(0x07000000),
                children: const {
                  0: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Text('Contacts'),
                  ),
                  1: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Text('Received'),
                  ),
                  2: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Text('Sent'),
                  ),
                },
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
                  children: [
                    GestureDetector(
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
                      child: Text(
                        'Accept',
                        style: TextStyles.labelSmall
                            .copyWith(color: ColorConstants.green),
                      ),
                    ),
                    const SizedBox(width: 20),
                    GestureDetector(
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
                      child: Text(
                        'Decline',
                        style: TextStyles.labelSmall
                            .copyWith(color: ColorConstants.red),
                      ),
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
          style: const TextStyle(color: CupertinoColors.systemGrey),
        ),
      ),
    );
  }
}
