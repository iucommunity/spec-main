import 'dart:ui';
import 'package:spectraven/common/widgets/story_editor/src/const/const.dart';
import 'package:spectraven/common/widgets/story_editor/src/controller/controller.dart';
import 'package:spectraven/common/widgets/story_editor/src/enums/story_editing_modes.dart';
import 'package:flutter/material.dart';

import 'sticker_top_view.dart';

class StickerControlView extends StatefulWidget {
  final FlutterStoryEditorController controller;
  final Function(String) onStickerClickListener;
  const StickerControlView(
      {super.key,
      required this.controller,
      required this.onStickerClickListener});

  @override
  State<StickerControlView> createState() => _StickerControlViewState();
}

class _StickerControlViewState extends State<StickerControlView> {
  bool isEmoji = true;
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Padding(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 16,
            children: [
              GestureDetector(
                  onTap: () {
                    widget.controller.setStoryEditingModeSelected =
                        StoryEditingModes.none;
                  },
                  child: Icon(Icons.close, color: Colors.white)),
              // StickerTopView(controller: widget.controller),
              // const SizedBox(
              //   height: 20,
              // ),
              // Center(
              //   child: Row(
              //     mainAxisAlignment: MainAxisAlignment.center,
              //     children: [
              //       Expanded(
              //         child: GestureDetector(
              //           onTap: () {
              //             setState(() {
              //               isEmoji = false;
              //             });
              //           },
              //           child: Container(
              //             padding: const EdgeInsets.symmetric(
              //                 horizontal: 25, vertical: 15),
              //             decoration: BoxDecoration(
              //               color: isEmoji == false
              //                   ? Colors.white
              //                   : const Color.fromRGBO(30, 36, 40, 1),
              //               borderRadius: const BorderRadius.only(
              //                 topLeft: Radius.circular(40),
              //                 bottomLeft: Radius.circular(40),
              //               ),
              //             ),
              //             child: Center(
              //               child: Text(
              //                 "Stickers",
              //                 style: TextStyle(
              //                     color: isEmoji == false
              //                         ? Colors.black
              //                         : Colors.white,
              //                     fontSize: 15),
              //               ),
              //             ),
              //           ),
              //         ),
              //       ),
              //       Expanded(
              //         child: GestureDetector(
              //           onTap: () {
              //             setState(() {
              //               isEmoji = true;
              //             });
              //           },
              //           child: Container(
              //             padding: const EdgeInsets.symmetric(
              //                 horizontal: 25, vertical: 15),
              //             decoration: BoxDecoration(
              //               color: isEmoji == true
              //                   ? Colors.white
              //                   : const Color.fromRGBO(30, 36, 40, 1),
              //               borderRadius: const BorderRadius.only(
              //                 topRight: Radius.circular(40),
              //                 bottomRight: Radius.circular(40),
              //               ),
              //             ),
              //             child: Center(
              //               child: Text(
              //                 "Emoji",
              //                 style: TextStyle(
              //                     color: isEmoji == true
              //                         ? Colors.black
              //                         : Colors.white,
              //                     fontSize: 15),
              //               ),
              //             ),
              //           ),
              //         ),
              //       ),
              //     ],
              //   ),
              // ),
              // const SizedBox(
              //   height: 20,
              // ),
              // Text(
              //   isEmoji == true ? "Emojis" : "Cuppy",
              //   style: const TextStyle(
              //       fontSize: 15,
              //       fontWeight: FontWeight.w600,
              //       color: Colors.grey),
              // ),
              // const SizedBox(height: 20),
              // if (isEmoji == false)
              //   Expanded(
              //     child: GridView.builder(
              //       gridDelegate:
              //           const SliverGridDelegateWithFixedCrossAxisCount(
              //               crossAxisCount: 4,
              //               mainAxisSpacing: 20,
              //               crossAxisSpacing: 20,
              //               childAspectRatio: 1.2),
              //       physics: const ScrollPhysics(),
              //       itemCount: Consts.stickers.length,
              //       itemBuilder: (context, index) {
              //         final String sticker = Consts.stickers[index];

              //         return GestureDetector(
              //           onTap: () {
              //             widget
              //                 .onStickerClickListener("assets/images/$sticker");
              //           },
              //           child: Image.asset("assets/images/$sticker"),
              //         );
              //       },
              //     ),
              //   )
              // else
              ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: 400),
                  child: GridView.builder(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 20,
                            crossAxisSpacing: 20,
                            childAspectRatio: 1.2),
                    physics: const ScrollPhysics(),
                    itemCount: Consts.emojies.length,
                    itemBuilder: (context, index) {
                      final String emoji = Consts.emojies[index];

                      return GestureDetector(
                        onTap: () {
                          widget
                              .onStickerClickListener("assets/emojies/$emoji");
                        },
                        child: Image.asset("assets/emojies/$emoji"),
                      );
                    },
                  ))
            ],
          ),
        )
      ],
    );
  }
}
