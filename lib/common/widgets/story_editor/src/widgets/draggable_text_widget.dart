import 'dart:async';
import 'package:spectraven/common/widgets/story_editor/src/const/filters.dart';
import 'package:spectraven/common/widgets/story_editor/src/controller/controller.dart';
import 'package:spectraven/common/widgets/story_editor/src/enums/story_editing_modes.dart';
import 'package:spectraven/common/widgets/story_editor/src/theme/style.dart';
import 'package:spectraven/common/widgets/story_editor/src/utils/matrix_gesture_detector.dart';
import 'package:spectraven/common/widgets/story_editor/src/views/text_control_views/text_control_view.dart';
import 'package:spectraven/common/widgets/story_editor/src/widgets/hue_color_picker_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class DraggableTextWidget extends StatefulWidget {
  final List<Widget> textList;
  final FlutterStoryEditorController controller;
  const DraggableTextWidget(
      {super.key, required this.textList, required this.controller});

  @override
  State<DraggableTextWidget> createState() => _DraggableTextWidgetState();
}

class _DraggableTextWidgetState extends State<DraggableTextWidget>
    with AutomaticKeepAliveClientMixin {
  FocusNode focusNode = FocusNode();
  final TextEditingController _textEditingController = TextEditingController();

  late final WidgetStatesController _statesController;
  final ValueNotifier<Matrix4> notifier = ValueNotifier(Matrix4.identity());

  /// [isKeyboardFocused] to control keyboard visibility
  bool isKeyboardFocused = false;

  /// [isFocusField] to control field focus
  bool isFocusField = true;

  /// [selectedTextStyle] to control styling of text
  TextStyle selectedTextStyle = fontStyles[0];

  /// [textColor] to control color of text
  HSVColor textColor = HSVColor.fromColor(ColorConstants.typo);

  /// [fontSize] to control sizing of text
  double fontSize = 20;

  late StreamSubscription<bool> keyboardSubscription;

  @override
  void initState() {
    super.initState();
    focusNode.requestFocus();

    _statesController = WidgetStatesController();

    _statesController.addListener(() {
      Set<WidgetState> states = _statesController.value;
      if (states.contains(WidgetState.focused)) {
        /// Listening to field states through [_statesController] and updating positioning and field focus
        if (mounted) {
          setState(() {
            isFocusField = true;
          });
        }
      } else {
        setState(() {
          isFocusField = false;
        });
      }
    });

    var keyboardVisibilityController = KeyboardVisibilityController();
    keyboardSubscription =
        keyboardVisibilityController.onChange.listen((bool visible) {
      if (mounted) {
        setState(() {
          isKeyboardFocused = visible;
        });
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
    _textEditingController.dispose();
    keyboardSubscription.cancel();
  }

  Widget buildTextWidget(notifier) {
    return MatrixGestureDetector(
      onMatrixUpdate: (m, tm, sm, rm) {
        notifier.value = m;
      },
      child: AnimatedBuilder(
        animation: notifier,
        builder: (BuildContext context, Widget? child) {
          return Transform(
              transform: notifier.value,
              child: Align(
                  alignment: Alignment.topCenter,
                  child: IntrinsicWidth(
                      child: TextField(
                    maxLines: null,
                    textInputAction: TextInputAction.newline,
                    statesController: _statesController,
                    textAlign: TextAlign.center,
                    onTap: () {
                      widget.controller.setStoryEditingModeSelected =
                          StoryEditingModes.text;
                    },
                    onTapOutside: (event) {
                      if (_textEditingController.text.isEmpty) {
                        widget.textList.removeLast();
                        widget.controller.setStoryEditingModeSelected =
                            StoryEditingModes.none;
                        focusNode.unfocus();
                      }
                    },
                    focusNode: focusNode,
                    style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.w500,
                            color: textColor.toColor())
                        .merge(selectedTextStyle)
                        .copyWith(color: textColor.toColor()),
                    controller: _textEditingController,
                    cursorColor: tealColor,
                    decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: "Add text",
                        hintStyle: TextStyle(fontSize: 20, color: Colors.grey)),
                  )))
              /*
            
            */
              );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Stack(
      children: [
        buildTextWidget(notifier),

        /// If keyboard is visible and field was focused
        /// show a [TextControlView]
        // if (isFocusField) TextControlView(controller: widget.controller),

        /// If keyboard is visible and field was focused
        /// show sizing controls
        if (widget.controller.editingModeSelected == StoryEditingModes.text)
          Positioned(
              right: 16,
              top: 0,
              child: Container(
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: ColorConstants.hint.withAlpha(50)),
                  child: IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () {
                      widget.controller.setStoryEditingModeSelected =
                          StoryEditingModes.none;
                      focusNode.unfocus();
                      setState(() {});
                    },
                  ))),
        if (widget.controller.editingModeSelected == StoryEditingModes.text)
          Positioned(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 0,
              right: 0,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                        padding: EdgeInsets.only(left: 16),
                        child: HueColorPickerSlider(
                          onChanged: (hsvColor) {
                            setState(() {
                              textColor = hsvColor;
                            });
                          },
                        )),
                    const SizedBox(height: 16),
                    Container(
                        height: 30,
                        margin: const EdgeInsets.only(
                            left: 10, right: 10, bottom: 5),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
                              onTap: () {
                                if (fontSize >= 60) return;
                                setState(() {
                                  fontSize += 5;
                                });
                              },
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 5),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: ColorConstants.primaryBlue,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                    child: Icon(
                                  Icons.text_increase,
                                  size: 25,
                                  color: Colors.white,
                                )),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                if (fontSize <= 15) return;
                                setState(() {
                                  fontSize -= 5;
                                });
                              },
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 5),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: ColorConstants.primaryBlue,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                    child: Icon(Icons.text_decrease,
                                        size: 25, color: Colors.white)),
                              ),
                            ),
                          ],
                        )),

                    /// If keyboard is visible and field was focused
                    /// show font styling controls
                    Container(
                      height: 40,
                      margin: const EdgeInsets.only(left: 10, right: 10),
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: fontStyles.length,
                        itemBuilder: (context, index) {
                          final singleTextStyle = fontStyles[index];
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedTextStyle = singleTextStyle;
                              });
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 5),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: ColorConstants.primaryBlue,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  width: 1.5,
                                  color: selectedTextStyle == singleTextStyle
                                      ? Colors.white
                                      : Colors.transparent,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  "Aa",
                                  style: fontStyles[index],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ])),
      ],
    );
  }

  @override
  bool get wantKeepAlive => true;
}
