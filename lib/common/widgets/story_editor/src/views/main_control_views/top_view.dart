import 'dart:ui';

import 'package:spectraven/common/widgets/story_editor/src/controller/controller.dart';
import 'package:spectraven/common/widgets/story_editor/src/enums/story_editing_modes.dart';
import 'package:spectraven/common/widgets/story_editor/src/widgets/draggable_sticker_widget.dart';
import 'package:spectraven/common/widgets/story_editor/src/widgets/draggable_text_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// TopView is a StatefulWidget that provides the top bar interface for story editing controls.
class TopView extends StatefulWidget {
  final XFile video; // The currently selected file for editing.
  final List<DraggableTextWidget>
      textList; // List of text widgets added to each file page.
  final List<DraggableStickerWidget>
      stickerList; // List of sticker widgets added to each file page.
  final VoidCallback
      onTextClickListener; // Callback for activating the text editing mode.
  final VoidCallback
      onTrimClickListener; // Callback for activating the text editing mode.
  final VoidCallback
      onFilterclickListener; // Callback for activating the text editing mode.
  final VoidCallback
      onStickersClickListener; // Callback for activating the stickers editing mode.
  final VoidCallback onUndoListener;
  final VoidCallback onSpeedClickListener;
  final VoidCallback onShapeClickListener;
  final VoidCallback onSave;
  final FlutterStoryEditorController
      controller; // Controller for managing editor state.

  // Constructor for initializing TopView with required parameters.
  const TopView(
      {super.key,
      required this.video,
      required this.controller,
      required this.onTextClickListener,
      required this.textList,
      required this.onStickersClickListener,
      required this.onTrimClickListener,
      required this.onFilterclickListener,
      required this.onSpeedClickListener,
      required this.onShapeClickListener,
      required this.onUndoListener,
      required this.onSave,
      required this.stickerList});

  @override
  State<TopView> createState() => _TopViewState();
}

// State class for TopView, handles the rendering of the top toolbar.
class _TopViewState extends State<TopView> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
        padding: EdgeInsets.zero,
        scrollDirection: Axis.vertical,
        child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                child: Container(
                    padding: const EdgeInsets.all(10),
                    color: const Color(0x8C232323),
                    child: Column(spacing: 16, children: [
                      GestureDetector(
                        onTap: widget.onTrimClickListener,
                        child: Icon(
                          Icons.cut,
                          size: 24,
                          color: widget.controller.editingModeSelected ==
                                  StoryEditingModes.trim
                              ? ColorConstants.primaryBlue
                              : Colors.white,
                        ),
                      ),
                      GestureDetector(
                        onTap: widget.onFilterclickListener,
                        child: Icon(
                          Icons.filter,
                          size: 24,
                          color: widget.controller.editingModeSelected ==
                                  StoryEditingModes.filters
                              ? ColorConstants.primaryBlue
                              : Colors.white,
                        ),
                      ),
                      GestureDetector(
                        onTap: widget.onShapeClickListener,
                        child: Icon(
                          Icons.shape_line_outlined,
                          size: 24,
                          color: widget.controller.editingModeSelected ==
                                  StoryEditingModes.shape
                              ? ColorConstants.primaryBlue
                              : Colors.white,
                        ),
                      ),
                      GestureDetector(
                        onTap: widget.onSpeedClickListener,
                        child: Icon(
                          Icons.video_settings,
                          size: 24,
                          color: widget.controller.editingModeSelected ==
                                  StoryEditingModes.speed
                              ? ColorConstants.primaryBlue
                              : Colors.white,
                        ),
                      ),
                      // Icon for accessing sticker controls.
                      GestureDetector(
                        onTap: widget.onStickersClickListener,
                        child: Icon(
                          Icons.emoji_emotions_outlined,
                          size: 24,
                          color: widget.controller.editingModeSelected ==
                                  StoryEditingModes.stickers
                              ? ColorConstants.primaryBlue
                              : Colors.white,
                        ),
                      ),
                      // Icon for accessing text controls.
                      GestureDetector(
                        onTap: widget.onTextClickListener,
                        child: const Icon(
                          Icons.title,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                      GestureDetector(
                        onTap: widget.onUndoListener,
                        child: const Icon(
                          Icons.undo,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                    ])))));
  }
}
