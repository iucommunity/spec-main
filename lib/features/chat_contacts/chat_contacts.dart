import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/widgets/chatview/chatview.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/features/chat_contacts/widget/chat_contact_item.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';

class ChatContacts extends StatefulWidget {
  const ChatContacts({super.key});

  @override
  ChatContactsState createState() => ChatContactsState();
}

class ChatContactsState extends State<ChatContacts> {
  late Query<Map<String, dynamic>> query;
  TextEditingController userNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    query = FirebaseFirestore.instance
        .collection('chatrooms')
        .where('users', arrayContains: AuthService.me!.uid)
        .orderBy('last_message.created_at', descending: true);
  }

  @override
  void dispose() {
    userNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myId = AuthService.me!.uid;

    return CupertinoPageScaffold(
        navigationBar: const CupertinoNavigationBar(
          middle: Text("Messages"),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: FirestoreListView.separated(
              query: query,
              padding: EdgeInsets.zero,
              pageSize: 10,
              loadingBuilder: (context) => const LoadingOverlay(),
              emptyBuilder: (context) =>
                  const NoDataWidget(text: 'No Contacts'),
              shrinkWrap: true,
              itemBuilder: (context, snapshot) {
                final data = snapshot.data();
                final usersInfo =
                    List<Map<String, dynamic>>.from(data['users_info']);

                // Get my info and contact info
                final myInfo = usersInfo.firstWhere(
                  (u) => u['id'] == myId,
                  orElse: () => {},
                );
                final contactInfo = usersInfo.firstWhere(
                  (u) => u['id'] != myId,
                  orElse: () => {},
                );

                final userName =
                    '${contactInfo['first_name'] ?? ''} ${contactInfo['last_name'] ?? ''}';

                // Prepare message preview
                String messagePreview = '';
                final lastMessage = data['last_message'];
                if (lastMessage != null) {
                  final sentByMe = lastMessage['sentBy'] == myId;
                  final prefix = sentByMe ? "You: " : "";

                  final type =
                      MessageType.tryParse(lastMessage['message_type']);
                  if (type == MessageType.text) {
                    messagePreview = prefix + (lastMessage['message'] ?? '');
                  } else if (type == MessageType.image) {
                    messagePreview = "${prefix}Image";
                  } else {
                    messagePreview = "${prefix}No message yet";
                  }
                }

                return GestureDetector(
                  onTap: () {
                    context.push('/chats/${snapshot.id}');
                  },
                  child: ChatContactItem(
                    senderName: userName,
                    messagePreview: messagePreview,
                    avatarUrl: contactInfo['avatar_url'] ?? '',
                    unreadCount: myInfo['unread_count'] ?? 0,
                  ),
                );
              },
              separatorBuilder: (context, index) => const SizedBox(height: 8),
            ),
          ),
        ));
  }
}
