import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
// reown_helper import removed along with the blockchain layer.

import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/firebase_service.dart';
import 'package:spectraven/core/services/yebo_ai_service.dart';
import 'package:spectraven/core/models/contact_model.dart';
import 'package:spectraven/features/video_feed/upload_video/contact_select.dart';
import 'package:spectraven/features/yebo_ai/yebo_message.dart';
import 'package:spectraven/features/yebo_ai/yebo_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_list_view/flutter_list_view.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:image_picker/image_picker.dart';
// reown_appkit page import removed along with the blockchain layer.
import 'package:uuid/uuid.dart';

class YeboAiMain extends StatefulWidget {
  const YeboAiMain({super.key});

  @override
  _YeboAiMainState createState() => _YeboAiMainState();
}

class _YeboAiMainState extends State<YeboAiMain> {
  final YeboAiService yeboService = YeboAiService();
  final TextEditingController controller = TextEditingController();
  late YeboState chatState;
  final whiteDarkStyle = MarkdownStyleSheet(
    // Paragraph
    p: TextStyle(fontSize: 16, color: Colors.white),
    a: TextStyle(
        fontSize: 16,
        color: ColorConstants.primaryBlue,
        decorationColor: ColorConstants.primaryBlue,
        decoration: TextDecoration.underline),
    // Headings
    h1: TextStyle(
        fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
    h2: TextStyle(
        fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
    h3: TextStyle(
        fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white),
    h4: TextStyle(
        fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white),
    h5: TextStyle(
        fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white),
    h6: TextStyle(
        fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),

    // Emphasis
    em: TextStyle(fontStyle: FontStyle.italic, color: Colors.white),
    strong: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
    // Blockquote
    blockquote: TextStyle(color: Colors.white70, fontStyle: FontStyle.italic),
    blockquoteDecoration: BoxDecoration(
      color: Colors.white10,
      border: Border(left: BorderSide(color: Colors.white30, width: 4)),
    ),

    // Code inline
    code: TextStyle(
      backgroundColor: Colors.white10,
      fontFamily: 'monospace',
      color: Colors.white,
      fontSize: 14,
    ),

    // Code block
    codeblockDecoration: BoxDecoration(
      color: Colors.black87,
      borderRadius: BorderRadius.circular(4),
    ),

    // Lists
    listBullet: TextStyle(color: Colors.white, fontSize: 16),

    // Horizontal rule
    horizontalRuleDecoration: BoxDecoration(
      border: Border(
        top: BorderSide(width: 1, color: Colors.white24),
      ),
    ),

    // Tables
    tableHead: TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 16,
      color: Colors.white,
    ),
    tableBody: TextStyle(fontSize: 16, color: Colors.white),
    tableHeadAlign: TextAlign.left,
    tableBorder: TableBorder.all(color: Colors.white24),
    tableColumnWidth: const FlexColumnWidth(),

    // Checkbox
    checkbox: TextStyle(color: Colors.white, fontSize: 16),
  );

  String message = "";
  bool isSendingMessage = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    chatState = YeboState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final chats = await FirebaseFirestore.instance
          .collection('yebo_state')
          .doc(AuthService.me!.uid)
          .collection('chats')
          .orderBy('created_at')
          .get();
      if (!mounted) return;
      setState(() {
        chatState.messages.addAll(chats.docs
            .map((chat) => YeboMessage(
                id: chat.id,
                message: chat.data()['text'],
                isBot: chat.data()['isBot'],
                imageUrls: List<String>.from(chat.data()['imageUrls'])))
            .toList()
            .reversed);
      });
      if (chatState.messages.isEmpty) {
        AppHelper.setShowLoading(true);
        await _sendMessage('');
        AppHelper.setShowLoading(false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.fromLTRB(
            16, MediaQuery.of(context).padding.top + 16, 16, 16),
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/backgrounds/yebo.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  iconSize: 24,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Color(0xFFEAECED)),
                ),
                Text("Yebo AI", style: TextStyles.h3),
                const Spacer(),
                GestureDetector(
                    onTap: () async {
                      if (chatState.isLoading) return;
                      AppHelper.showAlert(
                              context: context,
                              content:
                                  'Do you really want to clear this session?',
                              barrierDismissible: false)
                          .then((res) async {
                        if (res == "OK") {
                          try {
                            await FirebaseFirestore.instance
                                .collection('yebo_state')
                                .doc(AuthService.me?.uid)
                                .set({'previous_response_id': null});
                            await FirebaseFirestore.instance
                                .collection('yebo_state')
                                .doc(AuthService.me?.uid)
                                .collection('chats')
                                .get()
                                .then((value) {
                              for (var doc in value.docs) {
                                doc.reference.delete();
                              }
                            });
                            chatState.clear();
                            AppHelper.setShowLoading(true);
                            await _sendMessage('');
                            AppHelper.setShowLoading(false);
                          } catch (e) {
                            AppHelper.setShowLoading(false);
                            debugPrint('Failed to clear chat: $e');
                          }
                        }
                      });
                    },
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                            color: const Color(0x3c232323),
                            border: Border.all(color: const Color(0x1AEAECED)),
                            borderRadius: BorderRadius.circular(12)),
                        child: Row(children: [
                          Icon(
                            Icons.close,
                            size: 24,
                            color: chatState.isLoading
                                ? const Color(0x1AEAECED)
                                : Colors.white,
                          ),
                          Text("Clear",
                              style: TextStyles.s14w600.copyWith(
                                  color:
                                      chatState.isLoading ? ColorConstants.border : null))
                        ])))
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                      child: Stack(children: [
                    FlutterListView(
                        key: widget.key,
                        reverse: true,
                        delegate: FlutterListViewDelegate((context, index) {
                          final chat = chatState.messages[index];
                          return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Column(
                                  crossAxisAlignment: chat.isBot
                                      ? CrossAxisAlignment.start
                                      : CrossAxisAlignment.end,
                                  children: [
                                    chat.isBot
                                        ? const CircleAvatar(
                                            radius: 16,
                                            backgroundColor: Colors.transparent,
                                            backgroundImage: AssetImage(
                                                'assets/icons/yebo_ai.png'),
                                          )
                                        : CircleAvatar(
                                            radius: 16,
                                            backgroundColor:
                                                const Color(0x8C232323),
                                            backgroundImage: AuthService
                                                            .meDetail
                                                            ?.avatarUrl !=
                                                        null &&
                                                    AuthService.meDetail
                                                            ?.avatarUrl !=
                                                        ""
                                                ? CachedNetworkImageProvider(
                                                    AuthService
                                                        .meDetail!.avatarUrl)
                                                : null,
                                            child: AuthService.meDetail
                                                            ?.avatarUrl ==
                                                        null ||
                                                    AuthService.meDetail
                                                            ?.avatarUrl ==
                                                        ""
                                                ? Center(
                                                    child: Text(
                                                    AuthService
                                                        .meDetail!.firstName[0]
                                                        .toUpperCase(),
                                                    style: const TextStyle(
                                                        fontSize: 16,
                                                        color: Colors.white),
                                                  ))
                                                : null),
                                    Container(
                                      constraints: BoxConstraints(
                                        maxWidth:
                                            MediaQuery.of(context).size.width *
                                                0.8,
                                      ),
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                          color: const Color(0x8c232323),
                                          borderRadius:
                                              BorderRadius.circular(24),
                                          border: Border.all(
                                              color: const Color(0x1AEAECED))),
                                      child: Column(
                                        spacing: 16,
                                        crossAxisAlignment: chat.isBot
                                            ? CrossAxisAlignment.start
                                            : CrossAxisAlignment.end,
                                        children: [
                                          MarkdownBody(
                                              shrinkWrap: true,
                                              data: chat.message,
                                              styleSheet: whiteDarkStyle,
                                              onTapLink: onTapLink),
                                          // Text(chat.message,
                                          //     style: TextStyles.h5),
                                          if (chat.imageUrls != null &&
                                              chat.imageUrls!.isNotEmpty)
                                            GridView.builder(
                                                shrinkWrap: true,
                                                physics:
                                                    const NeverScrollableScrollPhysics(),
                                                gridDelegate:
                                                    SliverGridDelegateWithFixedCrossAxisCount(
                                                  crossAxisCount:
                                                      chat.imageUrls!.length ==
                                                              1
                                                          ? 1
                                                          : 2,
                                                  crossAxisSpacing: 10,
                                                  mainAxisSpacing: 10,
                                                ),
                                                padding: EdgeInsets.zero,
                                                itemCount:
                                                    chat.imageUrls!.length,
                                                itemBuilder: (context, index) => ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            24),
                                                    child: CachedNetworkImage(
                                                        memCacheHeight: 400,
                                                        imageUrl: chat
                                                            .imageUrls![index],
                                                        placeholder: (context,
                                                                url) =>
                                                            const LoadingOverlay(),
                                                        errorWidget: (context,
                                                                url, error) =>
                                                            const Icon(
                                                                Icons.error)))),
                                        ],
                                      ),
                                    ),
                                  ]));
                        },
                            childCount: chatState.messages.length,
                            keepPosition: true,
                            firstItemAlign: FirstItemAlign.end,
                            keepPositionOffset: 20,
                            onItemKey: (index) =>
                                chatState.messages[index].id)),
                    if (chatState.isLoading)
                      Positioned(
                          left: 0,
                          bottom: 8,
                          child: Text("Waiting for response...",
                              style: TextStyles.textSmall)),
                  ])),
                  Builder(builder: (context) {
                    return Column(children: [
                      TextField(
                        controller: controller,
                        style: const TextStyle(color: Colors.white),
                        maxLines: 5,
                        minLines: 1,
                        onChanged: (text) {
                          setState(() {
                            message = text;
                          });
                        },
                        decoration: InputDecoration(
                            hintText: 'Type a message...',
                            fillColor: const Color(0x8C1B1B1B),
                            filled: true,
                            suffix: GestureDetector(
                                onTap: () {
                                  if (message.isEmpty) return;
                                  _sendMessage(message);
                                },
                                child: CircleAvatar(
                                    radius: 12,
                                    backgroundColor:
                                        isSendingMessage || message.isEmpty
                                            ? const Color(0x4DFF1DA5)
                                            : ColorConstants.primaryBlue,
                                    child: const Icon(
                                        Icons.arrow_upward_rounded,
                                        color: Color(0x99EAECED),
                                        size: 12))),
                            hintStyle: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                              color: Colors.grey.shade600,
                              letterSpacing: 0.25,
                            ),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    const BorderSide(color: Color(0x1AEAECED))),
                            enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: Color(0x1AEAECED))),
                            focusedBorder: const OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(12)),
                                borderSide:
                                    BorderSide(color: Color(0x1AEAECED))),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12)),
                      )
                    ]);
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  onTapLink(text, href, title) async {
    href = href ?? '';
    if (href == 'upload_image') {
      AppHelper.setShowLoading(true);
      try {
        final selectedImages = await ImagePicker().pickMultiImage();
        if (selectedImages.isNotEmpty) {
          try {
            final images = selectedImages.take(4).map((x) => x.path).toList();
            final urls = await FirebaseService.storeImagesAndGetUrl(
                images, 'yebo_images/${AuthService.me?.uid}');
            await FirebaseFirestore.instance
                .collection('yebo_state')
                .doc(AuthService.me?.uid)
                .update({'image_urls': urls});
            _sendMessage('Upload completed', imageUrls: urls);
          } catch (e) {
            debugPrint('Image upload error: $e');
          }
        }
      } catch (e) {
        debugPrint('Image picker error: $e');
      } finally {
        AppHelper.setShowLoading(false);
      }
    } else if (href == 'select_contacts') {
      AppHelper.showPopup(context, const ContactSelect(), onPop: (val) async {
        if (val != null) {
          await FirebaseFirestore.instance
              .collection('yebo_state')
              .doc(AuthService.me?.uid)
              .update({
            'selected_contacts': List<ContactModel>.from(val)
                .map((item) => item.toMap())
                .toList()
          });
        }
      });
    } else if (href == 'connect_stripe') {
      final result = await FirebaseService.checkAccountCreated();
      if (!mounted) return;
      if (result == true) {
        AppHelper.showAlert(
            context: context, content: 'You\'ve already connected.');
      } else {
        AppHelper.showAccountOnboardingPage(context);
      }
    } else if (href == 'connect_wallet') {
      // Wallet connect link removed — blockchain layer is gone.
      AppHelper.showAlert(
          context: context,
          content: 'Wallet payments are no longer supported.');
    } else if (href.startsWith('event')) {
      // Navigator.pushNamed(context, MyRoutes.explorePurchaseTickets,
      //     arguments: {'event_id': href.split(':').last});
    } else if (href.startsWith('venue')) {
      // Navigator.pushNamed(context, MyRoutes.marketPlaceVenueDetails,
      //     arguments: {'venue_id': href.split(':').last});
    } else if (href.startsWith('catering')) {
      // Navigator.pushNamed(context, MyRoutes.marketPlaceCateringDetails,
      //     arguments: {'catering_id': href.split(':').last});
    } else if (href.startsWith('decoration')) {
      // Navigator.pushNamed(context, MyRoutes.marketPlaceDecorationDetails,
      //     arguments: {'decoration_id': href.split(':').last});
    } else if (href.startsWith('view_event')) {
      // Navigator.pushNamed(context, MyRoutes.eventDetail,
      //     arguments: {'event_id': href.split(':').last});
    }
  }

  Future<void> _sendMessage(String input,
      {List<String> imageUrls = const []}) async {
    if (isSendingMessage) return;
    isSendingMessage = true;
    controller.text = "";
    if (mounted) {
      setState(() {
        chatState.setLoading(true);
      });
    }
    if (input.isNotEmpty) {
      if (mounted) {
        setState(() {
          chatState.addMessage(YeboMessage(
            id: const Uuid().v4(),
            message: input,
            imageUrls: imageUrls,
            isBot: false,
          ));
        });
      }
    }
    try {
      final response = await yeboService.sendMessage(input, imageUrls);
      if (response == null) {
        if (mounted) {
          setState(() {
            chatState.addMessage(YeboMessage(
              id: const Uuid().v4(),
              message: 'Failed to process',
              isBot: true,
            ));
          });
        }
        return;
      }
      if (mounted) {
        setState(() {
          chatState.addMessage(YeboMessage(
            id: const Uuid().v4(),
            message: response['message'],
            isBot: true,
            imageUrls: List<String>.from(response['imageUrls'] ?? []),
          ));
        });
      }
    } catch (e) {
      debugPrint('Send message error: $e');
    } finally {
      if (mounted) {
        setState(() {
          chatState.setLoading(false);
          controller.text = '';
          isSendingMessage = false;
        });
      }
    }
  }
}
