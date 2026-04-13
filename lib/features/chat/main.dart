import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_list_view/flutter_list_view.dart';
import 'package:go_router/go_router.dart';

import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/chatview/chatview.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/chat_service.dart';
import 'package:spectraven/core/services/firebase_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/features/chat/models/theme.dart';
import 'package:uuid/uuid.dart';

class ChatScreen extends StatefulWidget {
  final String roomId;

  const ChatScreen({
    super.key,
    required this.roomId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  AppTheme theme = DarkTheme();

  late ChatController _chatController;
  final FlutterListViewController scrollController =
      FlutterListViewController();

  bool _loading = true;

  late ChatUser _currentUser;
  late ChatUser _otherUser;

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  Future<void> _initChat() async {
    final myId = AuthService.me!.uid;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('chatrooms')
          .doc(widget.roomId)
          .get();

      if (!doc.exists) {
        throw Exception('Chat room not found');
      }

      final data = doc.data()!;

      // Restore chatroom if user had deleted it
      final deletedBy = List<String>.from(data['deleted_by'] ?? []);
      if (deletedBy.contains(myId)) {
        await FirebaseFirestore.instance
            .collection('chatrooms')
            .doc(widget.roomId)
            .update({
          'deleted_by': FieldValue.arrayRemove([myId]),
        });
      }

      final List usersInfo = data['users_info'];

      final myInfo =
          usersInfo.firstWhere((u) => u['id'] == myId, orElse: () => null);
      final otherInfo =
          usersInfo.firstWhere((u) => u['id'] != myId, orElse: () => null);

      if (myInfo == null || otherInfo == null) {
        throw Exception('Invalid chatroom users');
      }

      _currentUser = ChatUser(
        id: myInfo['id'],
        name: 'You',
        profilePhoto: myInfo['avatar_url'],
      );

      _otherUser = ChatUser(
        id: otherInfo['id'],
        name: '${otherInfo['first_name']} ${otherInfo['last_name']}'.trim(),
        profilePhoto: otherInfo['avatar_url'],
      );

      ChatService.clearUnread(widget.roomId);

      _chatController = ChatController(
        initialMessageList: [],
        scrollController: scrollController,
        currentUser: _currentUser,
        otherUsers: [_otherUser],
        roomId: widget.roomId,
      );

      if (mounted) {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
          context: context,
          content: 'Failed to load chat',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return AppScaffold(
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    return ScaffoldMessenger(
        child: AppScaffold(
            body: SafeArea(
      child: ChatView(
        roomId: widget.roomId,
        userId: _otherUser.id,
        chatController: _chatController,
        onSendTap: _onSendTap,
        repliedMessageConfig: RepliedMessageConfiguration(
            repliedMsgAutoScrollConfig:
                RepliedMsgAutoScrollConfig(enableScrollToRepliedMsg: true)),
        messageConfig: MessageConfiguration(
            imageMessageConfig: ImageMessageConfiguration(hideShareIcon: true)),
        featureActiveConfig: const FeatureActiveConfig(
            enableChatSeparator: true,
            receiptsBuilderVisibility: true,
            enableScrollToBottomButton: true,
            enablePagination: true,
            enableOtherUserName: false),
        scrollToBottomButtonConfig: ScrollToBottomButtonConfig(
          backgroundColor: theme.textFieldBackgroundColor,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 30,
            color: AppColors.textPrimary,
          ),
        ),
        chatViewState: ChatViewState.hasMessages,
        appBar: ChatViewAppBar(
          elevation: theme.elevation,
          backGroundColor: Colors.transparent,
          profilePicture: _otherUser.profilePhoto,
          backArrowColor: theme.backArrowColor,
          chatTitle: _otherUser.name,
          userId: _otherUser.id,
          onUserTap: () {
            context.push('/browse_profile/${_otherUser.id}');
          },
          chatTitleTextStyle: TextStyle(
            color: theme.appBarTitleTextStyle,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
          userStatus: "online",
          userStatusTextStyle:
              const TextStyle(color: AppColors.textSecondary),
        ),
        chatBackgroundConfig: ChatBackgroundConfiguration(
          backgroundColor: theme.backgroundColor,
        ),
        sendMessageConfig: SendMessageConfiguration(
          allowRecordingVoice: false,
          replyDialogColor: theme.replyDialogColor,
          replyTitleColor: theme.replyTitleColor,
          closeIconColor: theme.closeIconColor,
          defaultSendButtonColor: theme.sendButtonColor,
          textFieldBackgroundColor: theme.textFieldBackgroundColor,
          imagePickerIconsConfig: ImagePickerIconsConfiguration(
              cameraIconColor: AppColors.icon,
              galleryIconColor: AppColors.icon),
          textFieldConfig: TextFieldConfiguration(
              hintStyle: TextStyle(color: AppColors.textMuted),
              textStyle: TextStyle(color: theme.textFieldTextColor),
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
        ),
        chatBubbleConfig: ChatBubbleConfiguration(
          outgoingChatBubbleConfig: ChatBubble(
            color: theme.outgoingChatBubbleColor,
            textStyle: const TextStyle(color: Colors.white),
          ),
          inComingChatBubbleConfig: ChatBubble(
            color: theme.inComingChatBubbleColor,
            textStyle: TextStyle(color: theme.inComingChatBubbleTextColor),
          ),
        ),
        profileCircleConfig: ProfileCircleConfiguration(
          profileImageUrl: _currentUser.profilePhoto,
        ),
      ),
    )));
  }

  Future<void> _onSendTap(
    String message,
    ReplyMessage replyMessage,
    MessageType messageType,
  ) async {
    if (messageType == MessageType.image) {
      AppHelper.setShowLoading(true);
      final url = await FirebaseService.storeImageAndGetUrl(
          message, 'chat/${widget.roomId}', Uuid().v4());
      AppHelper.setShowLoading(false);

      if (url.isEmpty) {
        if (mounted) {
          AppHelper.showAlert(
            context: context,
            content: 'Failed to upload image',
          );
        }
        return;
      }
      message = url;
    }

    final newMessage = Message(
      message: message,
      sentBy: _currentUser.id,
      replyMessage: replyMessage,
      messageType: messageType,
      status: MessageStatus.pending,
    );

    try {
      await ChatService.addMessage(
        widget.roomId,
        _otherUser.id,
        newMessage,
      );
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
          context: context,
          content: 'Failed to send message',
        );
      }
    }
  }
}
