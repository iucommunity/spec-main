import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/widgets/chatview/chatview.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/chat_contacts/widget/chat_contact_item.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';

class ChatContacts extends StatefulWidget {
  const ChatContacts({super.key});

  @override
  ChatContactsState createState() => ChatContactsState();
}

class ChatContactsState extends State<ChatContacts> {
  final _anim = ListAnimationTracker();
  late Query<Map<String, dynamic>> query;
  TextEditingController userNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final uid = AuthService.me?.uid;
    if (uid != null) {
      query = FirebaseFirestore.instance
          .collection('chatrooms')
          .where('users', arrayContains: uid)
          .where('last_message', isNotEqualTo: null)
          .orderBy('last_message', descending: true)
          .orderBy('last_message.created_at', descending: true);
    }
  }

  @override
  void dispose() {
    userNameController.dispose();
    super.dispose();
  }

  void _showDeleteAllConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Delete all chat history'),
        content: const Text(
          'Are you sure you want to delete all your chat conversations? This action cannot be undone.',
        ),
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteAllChats();
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAllChats() async {
    final uid = AuthService.me?.uid;
    if (uid == null) return;

    try {
      final chatrooms = await FirebaseFirestore.instance
          .collection('chatrooms')
          .where('users', arrayContains: uid)
          .get();

      final batch = FirebaseFirestore.instance.batch();
      for (final doc in chatrooms.docs) {
        // Mark as deleted for this user instead of deleting
        batch.update(doc.reference, {
          'deleted_by': FieldValue.arrayUnion([uid]),
        });
      }
      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All chat history deleted')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete chat history')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = AuthService.me?.uid;

    if (myId == null) {
      return AppScaffold(
        appBar: AppBar(
          title: const Text('Messages'),
        ),
        body: const Center(child: Text('User not authenticated')),
      );
    }

    return AppScaffold(
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Messages',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        actions: [
          PopupMenuButton(
            onSelected: (value) {
              if (value == 'delete_all') {
                _showDeleteAllConfirmation(context);
              }
            },
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem(
                value: 'delete_all',
                child: Text('Delete all chat history'),
              ),
            ],
          ),
        ],
      ),
      body: FirestoreListView.separated(
        query: query,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        pageSize: 10,
        loadingBuilder: (context) => const LoadingOverlay(),
        emptyBuilder: (context) =>
            const NoDataWidget(text: 'No Messages'),
        shrinkWrap: true,
        itemBuilder: (context, snapshot) {
          final data = snapshot.data();

          // Skip if current user has deleted this chatroom
          final deletedBy = List<String>.from(data['deleted_by'] ?? []);
          if (deletedBy.contains(myId)) {
            return const SizedBox.shrink();
          }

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
              messagePreview = prefix + "Image";
            } else {
              messagePreview = prefix + "No message yet";
            }
          }

          return _anim.wrap(
            Dismissible(
              key: ValueKey(snapshot.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.error, size: 24),
              ),
              onDismissed: (_) async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await FirebaseFunctions.instance
                      .httpsCallable('deleteChatroom')
                      .call({'chatroomId': snapshot.id});
                } catch (e) {
                  if (!mounted) return;
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Failed to delete chat history. Please try again.'),
                    ),
                  );
                }
              },
              child: GestureDetector(
                onTap: () {
                  context.push('/chats/${snapshot.id}');
                },
                child: ChatContactItem(
                  senderName: userName,
                  messagePreview: messagePreview,
                  avatarUrl: contactInfo['avatar_url'] ?? '',
                  unreadCount: myInfo['unread_count'] ?? 0,
                ),
              ),
            ),
          );
        },
        separatorBuilder: (context, index) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Divider(
            color: AppColors.divider,
            height: 1,
          ),
        ),
      ),
    );
  }
}
