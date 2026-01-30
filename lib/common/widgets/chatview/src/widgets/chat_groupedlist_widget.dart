/*
 * Copyright (c) 2022 Simform Solutions
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be
 * included in all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 */
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/chatview/chatview.dart';
import 'package:spectraven/common/widgets/chatview/src/extensions/extensions.dart';
import 'package:spectraven/common/widgets/chatview/src/widgets/suggestions/suggestion_list.dart';
import 'package:spectraven/common/widgets/chatview/src/widgets/type_indicator_widget.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/chat_service.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_list_view/flutter_list_view.dart';

import 'chat_bubble_widget.dart';
import 'chat_group_header.dart';

class ChatGroupedListWidget extends StatefulWidget {
  const ChatGroupedListWidget(
      {super.key,
      required this.showPopUp,
      required this.scrollController,
      required this.replyMessage,
      required this.assignReplyMessage,
      required this.onChatListTap,
      required this.onChatBubbleLongPress,
      required this.isEnableSwipeToSeeTime,
      required this.roomId,
      required this.userId});

  /// Allow user to swipe to see time while reaction pop is not open.
  final bool showPopUp;

  /// Pass scroll controller
  final FlutterListViewController scrollController;

  /// Provides reply message if actual message is sent by replying any message.
  final ReplyMessage replyMessage;

  /// Provides callback for assigning reply message when user swipe on chat bubble.
  final MessageCallBack assignReplyMessage;

  /// Provides callback when user tap anywhere on whole chat.
  final VoidCallBack onChatListTap;

  /// Provides callback when user press chat bubble for certain time then usual.
  final void Function(double, double, Message) onChatBubbleLongPress;

  /// Provide flag for turn on/off to see message crated time view when user
  /// swipe whole chat.
  final bool isEnableSwipeToSeeTime;

  final String userId;

  final String roomId;

  @override
  State<ChatGroupedListWidget> createState() => _ChatGroupedListWidgetState();
}

class _ChatGroupedListWidgetState extends State<ChatGroupedListWidget>
    with TickerProviderStateMixin {
  bool get showPopUp => widget.showPopUp;
  List<dynamic> newList = [];
  bool highlightMessage = false;
  final ValueNotifier<String?> _replyId = ValueNotifier(null);

  AnimationController? _animationController;
  Animation<Offset>? _slideAnimation;

  FeatureActiveConfig? featureActiveConfig;

  ChatController? chatController;

  bool get isEnableSwipeToSeeTime => widget.isEnableSwipeToSeeTime;

  ChatBackgroundConfiguration get chatBackgroundConfig =>
      chatListConfig.chatBackgroundConfig;

  double chatTextFieldHeight = 0;
  late Query query;

  String lastMessageId = "";
  int unreadCount = 0;

  @override
  void initState() {
    super.initState();
    query = FirebaseFirestore.instance
        .collection('chatrooms')
        .doc(widget.roomId)
        .collection('messages')
        .orderBy('created_at', descending: true);
    _initializeAnimation();
    updateChatTextFieldHeight();

    widget.scrollController.sliverController.onPaintItemPositionsCallback =
        (a, b) {
      if (b.isEmpty) return;
      if (b.first.index <= 2 && unreadCount != 0) {
        ChatService.clearUnread(widget.roomId);
        setState(() {
          unreadCount = 0;
        });
      }
    };
  }

  @override
  void didUpdateWidget(covariant ChatGroupedListWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    updateChatTextFieldHeight();
  }

  void updateChatTextFieldHeight() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        chatTextFieldHeight =
            chatViewIW?.chatTextFieldViewKey.currentContext?.size?.height ?? 10;
      });
    });
  }

  void _initializeAnimation() {
    // When this flag is on at that time only animation controllers will be
    // initialized.
    if (isEnableSwipeToSeeTime) {
      _animationController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 250),
      );
      _slideAnimation = Tween<Offset>(
        begin: const Offset(0.0, 0.0),
        end: const Offset(0.0, 0.0),
      ).animate(
        CurvedAnimation(
          curve: Curves.decelerate,
          parent: _animationController!,
        ),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (chatViewIW != null) {
      featureActiveConfig = chatViewIW!.featureActiveConfig;
      chatController = chatViewIW!.chatController;
    }
    _initializeAnimation();
  }

  @override
  Widget build(BuildContext context) {
    // final suggestionsListConfig =
    //     suggestionsConfig?.listConfig ?? const SuggestionListConfig();
    return Stack(children: [
      GestureDetector(
        // onHorizontalDragUpdate: (details) =>
        //     isEnableSwipeToSeeTime && !showPopUp
        //         ? _onHorizontalDrag(details)
        //         : null,
        // onHorizontalDragEnd: (details) =>
        //     isEnableSwipeToSeeTime && !showPopUp
        //         ? _animationController?.reverse()
        //         : null,
        onTap: widget.onChatListTap,
        child: _animationController != null
            ? AnimatedBuilder(
                animation: _animationController!,
                builder: (context, child) {
                  return _chatStreamBuilder;
                },
              )
            : _chatStreamBuilder,
      ),
      if (unreadCount > 0)
        Align(
          alignment: Alignment.topCenter,
          child: Container(
              decoration: BoxDecoration(
                  color: ColorConstants.primaryBlue,
                  borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                textAlign: TextAlign.center,
                "$unreadCount unread message${unreadCount > 1 ? 's' : ''}",
                style: const TextStyle(color: Colors.white, fontSize: 20),
              )),
        )
    ]);
    // if (chatController != null)
    //   ValueListenableBuilder(
    //     valueListenable: chatController!.typingIndicatorNotifier,
    //     builder: (context, value, child) => TypingIndicator(
    //       typeIndicatorConfig: chatListConfig.typeIndicatorConfig,
    //       chatBubbleConfig:
    //           chatListConfig.chatBubbleConfig?.inComingChatBubbleConfig,
    //       showIndicator: value,
    //     ),
    //   ),
    // if (chatController != null)
    //   Flexible(
    //     child: Align(
    //       alignment: suggestionsListConfig.axisAlignment.alignment,
    //       child: const SuggestionList(),
    //     ),
    //   ),

    // Adds bottom space to the message list, ensuring it is displayed
    // above the message text field.
  }

  Future<void> _onReplyTap(String id) async {
    print(123);
    // Finds the replied message if exists
    final repliedMsgAutoScrollConfig =
        chatListConfig.repliedMessageConfig?.repliedMsgAutoScrollConfig;
    final highlightDuration = repliedMsgAutoScrollConfig?.highlightDuration ??
        const Duration(milliseconds: 300);
    int index = newList.indexWhere(
        (message) => message['type'] == 'message' && id == message['data'].id);
    if (index == -1) {
      widget.scrollController.sliverController.jumpToIndex(newList.length - 1);
      await Future.delayed(const Duration(milliseconds: 500));
      _onReplyTap(id);
      return;
    }
    await widget.scrollController.sliverController.animateToIndex(index,
        curve:
            repliedMsgAutoScrollConfig?.highlightScrollCurve ?? Curves.easeIn,
        duration: highlightDuration);
    if (repliedMsgAutoScrollConfig?.enableHighlightRepliedMsg ?? false) {
      _replyId.value = id;
      Future.delayed(highlightDuration, () {
        _replyId.value = null;
      });
    }
  }

  /// When user swipe at that time only animation is assigned with value.
  void _onHorizontalDrag(DragUpdateDetails details) {
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.0),
      end: const Offset(-0.2, 0.0),
    ).animate(
      CurvedAnimation(
        curve: chatBackgroundConfig.messageTimeAnimationCurve,
        parent: _animationController!,
      ),
    );

    details.delta.dx > 1
        ? _animationController?.reverse()
        : _animationController?.forward();
  }

  @override
  void dispose() {
    _animationController?.dispose();
    _replyId.dispose();
    super.dispose();
  }

  Widget get _chatStreamBuilder {
    return FirestoreQueryBuilder(
      pageSize: 20,
      query: query,
      builder: (context, snapshot, _) {
        if (snapshot.isFetching) {
          return const LoadingOverlay();
        }
        if (snapshot.hasError) {
          return Text('error ${snapshot.error}');
        }

        if (snapshot.docs.isEmpty) {
          return const NoDataWidget(text: 'No messages');
        }
        final messages = snapshot.docs
            .map((doc) =>
                Message.fromJson(doc.data() as Map<String, dynamic>, doc.id))
            .toList();
        if (lastMessageId != messages[0].id) {
          // if (widget.scrollController.position.pixels <= 20)
          //   ChatService.clearUnread(widget.roomId);
          int lastMessageIndex =
              messages.indexWhere((message) => message.id == lastMessageId);

          lastMessageId = messages[0].id;
          WidgetsBinding.instance.addPostFrameCallback((d) {
            setState(() {
              unreadCount = max(lastMessageIndex, 0);
            });
          });
        }
        newList = _getDateSeparated(messages);
        return Padding(
            padding: EdgeInsets.only(bottom: chatTextFieldHeight),
            child: FlutterListView(
                key: widget.key,
                controller: widget.scrollController,
                delegate: FlutterListViewDelegate(
                  (context, index) {
                    // if we reached the end of the currently obtained items, we try to
                    // obtain more items
                    if (snapshot.hasMore && index + 1 == snapshot.docs.length) {
                      // Tell FirestoreQueryBuilder to try to obtain more items.
                      // It is safe to call this function from within the build method.
                      print('--------fetchmore ${snapshot.docs.length}');
                      snapshot.fetchMore();
                    }

                    /// Check [messageSeparator] contains group separator for [index]
                    final data = newList[index];
                    if (data['type'] == 'date') {
                      /// Increase counter each time
                      /// after separating messages with separator
                      return _groupSeparator(
                        data['data'],
                      );
                    }

                    return ValueListenableBuilder<String?>(
                      valueListenable: _replyId,
                      builder: (context, state, child) {
                        final message = data['data'];
                        final enableScrollToRepliedMsg = chatListConfig
                                .repliedMessageConfig
                                ?.repliedMsgAutoScrollConfig
                                .enableScrollToRepliedMsg ??
                            false;
                        return ChatBubbleWidget(
                          // key: message.key,
                          message: message,
                          slideAnimation: _slideAnimation,
                          onLongPress: (yCoordinate, xCoordinate) =>
                              widget.onChatBubbleLongPress(
                            yCoordinate,
                            xCoordinate,
                            message,
                          ),
                          onSwipe: widget.assignReplyMessage,
                          shouldHighlight: state == message.id,
                          onReplyTap: enableScrollToRepliedMsg
                              ? (replyId) => _onReplyTap(replyId)
                              : null,
                        );
                      },
                    );
                  },
                  childCount: newList.length,
                  keepPosition: true,
                  keepPositionOffset: 20,
                  onItemKey: (index) => newList[index]['id'],
                ),
                physics:
                    showPopUp ? const NeverScrollableScrollPhysics() : null,
                // shrinkWrap: true,
                reverse: true));
      },
    );
  }

  List<Message> sortMessage(List<Message> messages) {
    final elements = [...messages];
    elements.sort(
      chatBackgroundConfig.messageSorter ??
          (a, b) => a.createdAt.compareTo(b.createdAt),
    );
    if (chatBackgroundConfig.groupedListOrder.isAsc) {
      return elements.toList();
    } else {
      return elements.reversed.toList();
    }
  }

  /// return DateTime by checking lastMatchedDate and message created DateTime
  DateTime _groupBy(
    Message message,
    DateTime lastMatchedDate,
  ) {
    /// If the conversation is ongoing on the same date,
    /// return the same date [lastMatchedDate].

    /// When the conversation starts on a new date,
    /// we are returning new date [message.createdAt].
    return lastMatchedDate.getDateFromDateTime ==
            message.createdAt.getDateFromDateTime
        ? lastMatchedDate
        : message.createdAt;
  }

  Widget _groupSeparator(DateTime createdAt) {
    return featureActiveConfig?.enableChatSeparator ?? false
        ? _GroupSeparatorBuilder(
            separator: createdAt,
            defaultGroupSeparatorConfig:
                chatBackgroundConfig.defaultGroupSeparatorConfig,
            groupSeparatorBuilder: chatBackgroundConfig.groupSeparatorBuilder,
          )
        : const SizedBox.shrink();
  }

  List<dynamic> _getDateSeparated(List<Message> messages) {
    /// Holds index and separator mapping to display in chat
    List<dynamic> updated = [];
    for (var i = 0; i < messages.length; i++) {
      if (i > 0 &&
          messages[i - 1].createdAt.getDateFromDateTime !=
              messages[i].createdAt.getDateFromDateTime) {
        /// Group separator when previous message and
        /// current message time differ
        updated.add({
          'type': 'date',
          'data': messages[i - 1].createdAt,
          'id': messages[i - 1].createdAt.toIso8601String()
        });
      }
      updated
          .add({'type': 'message', 'data': messages[i], 'id': messages[i].id});
    }
    if (messages.isNotEmpty) {
      updated.add({
        'type': 'date',
        'data': messages.last.createdAt,
        'id': messages.last.createdAt.toIso8601String()
      });
    }
    return updated;
  }
}

class _GroupSeparatorBuilder extends StatelessWidget {
  const _GroupSeparatorBuilder({
    Key? key,
    required this.separator,
    this.groupSeparatorBuilder,
    this.defaultGroupSeparatorConfig,
  }) : super(key: key);
  final DateTime separator;
  final StringWithReturnWidget? groupSeparatorBuilder;
  final DefaultGroupSeparatorConfiguration? defaultGroupSeparatorConfig;

  @override
  Widget build(BuildContext context) {
    return groupSeparatorBuilder != null
        ? groupSeparatorBuilder!(separator.toString())
        : ChatGroupHeader(
            day: separator,
            groupSeparatorConfig: defaultGroupSeparatorConfig,
          );
  }
}
