import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/video_service.dart';
import 'package:spectraven/core/models/comment_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/comment_item.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class CommentSheet extends StatefulWidget {
  final String videoId;
  final VoidCallback onCommentAdded;
  const CommentSheet(
      {super.key, required this.videoId, required this.onCommentAdded});

  @override
  _CommentSheetState createState() => _CommentSheetState();
}

class _CommentSheetState extends State<CommentSheet> {
  TextEditingController controller = TextEditingController();
  ScrollController scrollController = ScrollController();
  bool showSend = false;
  bool isSending = false;
  bool isLoading = false;
  List<CommentModel> comments = [];
  DocumentSnapshot? lastDoc;

  @override
  void initState() {
    super.initState();
    scrollController.addListener(() {
      if (scrollController.position.pixels >=
          scrollController.position.maxScrollExtent + 50) {
        loadComments();
      }
    });
    loadComments();
  }

  loadComments() async {
    if (isLoading) return;
    isLoading = true;
    try {
      Query query = FirebaseFirestore.instance
          .collection('videos')
          .doc(widget.videoId)
          .collection('comments')
          .orderBy('created_at')
          .limit(10);
      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc!);
      }
      final result = await query.get();
      if (result.docs.isNotEmpty) {
        lastDoc = result.docs.last;
        if (mounted) {
          setState(() {
            comments.addAll(result.docs.map((doc) =>
                CommentModel.fromMap(doc.data() as Map<String, dynamic>)));
          });
        }
      }
    } catch (e) {
      print('---------------Failed to load comments $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: FocusManager.instance.primaryFocus?.unfocus,
        child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.7,
            child: CupertinoPageScaffold(
                backgroundColor: Colors.transparent,
                child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                    child: Column(children: [
                      Stack(children: [
                        Align(
                            alignment: Alignment.center,
                            child: Text("Comments", style: TextStyles.h4)),
                        Align(
                            alignment: Alignment.centerRight,
                            child: GestureDetector(
                                onTap: () {
                                  Navigator.pop(context);
                                },
                                child: const Icon(Icons.close,
                                    color: Colors.white)))
                      ]),
                      const SizedBox(height: 20),
                      Expanded(
                          child: Stack(children: [
                        !isLoading && comments.isEmpty
                            ? const NoDataWidget(text: "No Comments")
                            : ListView.builder(
                                controller: scrollController,
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                itemCount: comments.length,
                                itemBuilder: (context, index) {
                                  return CommentItem(comment: comments[index]);
                                }),
                        if (isLoading) const LoadingOverlay()
                      ])),
                      const SizedBox(height: 8),
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AvatarWidget(
                                avatarUrl: AuthService.meDetail!.avatarUrl,
                                name: AuthService.meDetail!.firstName,
                                radius: 20),
                            const SizedBox(width: 8),
                            Flexible(
                                child: MyInput(
                                    multiline: true,
                                    maxLines: 3,
                                    keyboardType: TextInputType.multiline,
                                    onChange: (val) {
                                      setState(() {
                                        showSend = val.trim().isNotEmpty;
                                      });
                                    },
                                    controller: controller,
                                    placeholder: 'Add a comment...',
                                    suffixIcon: showSend
                                        ? GestureDetector(
                                            onTap: onSend,
                                            child: CircleAvatar(
                                                radius: 12,
                                                backgroundColor: isSending
                                                    ? Colors.grey
                                                    : ColorConstants
                                                        .primaryBlue,
                                                child: const Icon(
                                                    Icons.arrow_upward_rounded,
                                                    color: Colors.white,
                                                    size: 18)))
                                        : null))
                          ])
                    ])))));
  }

  onSend() async {
    if (isSending) return;
    setState(() {
      isSending = true;
    });
    try {
      await VideoService.addComment(widget.videoId, controller.text);
      loadComments();
      widget.onCommentAdded();
    } catch (e) {
      AppHelper.showAlert(
          context: context, content: 'Failed to Leave a Comment');
    } finally {
      FocusScope.of(context).unfocus();
      setState(() {
        controller.text = "";
        isSending = false;
      });
    }
  }
}
