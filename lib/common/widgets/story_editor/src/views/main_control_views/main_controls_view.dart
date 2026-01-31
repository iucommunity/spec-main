// Import necessary Dart and Flutter packages.
import 'package:spectraven/common/widgets/story_editor/src/controller/controller.dart';
import 'package:spectraven/common/widgets/story_editor/src/enums/story_editing_modes.dart';
import 'package:spectraven/common/widgets/story_editor/src/widgets/draggable_sticker_widget.dart';
import 'package:spectraven/common/widgets/story_editor/src/widgets/draggable_text_widget.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// Import additional custom views for different aspects of the UI.
import 'top_view.dart';

class MainControlsView extends StatefulWidget {
  final XFile video; // Optional list of media files selected for editing.
  final FlutterStoryEditorController
      controller; // Controller for managing editor states and interactions.
  final List<double>
      selectedFilter; // List of filters applied to each media file.
  final List<DraggableTextWidget>
      textList; // Lists of draggable text widgets for each page.
  final List<DraggableStickerWidget>
      stickerList; // Lists of draggable sticker widgets for each page.
  final VoidCallback onTextClickListener; // Callback for activating text mode.
  final VoidCallback
      onStickersClickListener; // Callback for activating stickers mode.
  final VoidCallback onUndoListener;
  final bool isFocused; // Flag to check if the keyboard is focused.
  final VoidCallback onSave;
  const MainControlsView(
      {super.key,
      required this.controller,
      required this.isFocused,
      required this.selectedFilter,
      required this.onTextClickListener,
      required this.textList,
      required this.onStickersClickListener,
      required this.onUndoListener,
      required this.stickerList,
      required this.onSave,
      required this.video});

  @override
  State<MainControlsView> createState() => _MainControlsViewState();
}

class _MainControlsViewState extends State<MainControlsView> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return _buildTop();
  }

  // Function to build the top view of the editor.
  Widget _buildTop() {
    return TopView(
      stickerList: widget.stickerList,
      textList: widget.textList,
      controller: widget.controller,
      onTextClickListener: () {
        widget.onTextClickListener();
      },
      onTrimClickListener: () {
        if (widget.controller.editingModeSelected == StoryEditingModes.trim) {
          widget.controller.setStoryEditingModeSelected =
              StoryEditingModes.none;
        } else {
          widget.controller.setStoryEditingModeSelected =
              StoryEditingModes.trim;
        }
      },
      onFilterclickListener: () {
        if (widget.controller.editingModeSelected == StoryEditingModes.filters) {
          widget.controller.setStoryEditingModeSelected =
              StoryEditingModes.none;
        } else {
          widget.controller.setStoryEditingModeSelected =
              StoryEditingModes.filters;
        }
      },
      onSpeedClickListener: () {
        if (widget.controller.editingModeSelected == StoryEditingModes.speed) {
          widget.controller.setStoryEditingModeSelected =
              StoryEditingModes.none;
        } else {
          widget.controller.setStoryEditingModeSelected =
              StoryEditingModes.speed;
        }
      },
      onShapeClickListener: () {
        if (widget.controller.editingModeSelected == StoryEditingModes.shape) {
          widget.controller.setStoryEditingModeSelected =
              StoryEditingModes.none;
        } else {
          widget.controller.setStoryEditingModeSelected =
              StoryEditingModes.shape;
        }
      },
      onStickersClickListener: () {
        if (widget.controller.editingModeSelected == StoryEditingModes.stickers) {
          widget.controller.setStoryEditingModeSelected =
              StoryEditingModes.none;
        } else {
          widget.controller.setStoryEditingModeSelected =
              StoryEditingModes.stickers;
        }
      },
      onUndoListener: () {
        widget.onUndoListener();
      },
      onSave: widget.onSave,
      video: widget.video,
    );
  }
}
