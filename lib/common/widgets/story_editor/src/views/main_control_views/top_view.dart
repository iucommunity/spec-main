import 'dart:ui';

import 'package:spectraven/common/widgets/story_editor/src/controller/controller.dart';
import 'package:spectraven/common/widgets/story_editor/src/enums/story_editing_modes.dart';
import 'package:spectraven/common/widgets/story_editor/src/widgets/draggable_sticker_widget.dart';
import 'package:spectraven/common/widgets/story_editor/src/widgets/draggable_text_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class TopView extends StatefulWidget {
  final XFile video;
  final List<DraggableTextWidget> textList;
  final List<DraggableStickerWidget> stickerList;
  final VoidCallback onTextClickListener;
  final VoidCallback onTrimClickListener;
  final VoidCallback onFilterclickListener;
  final VoidCallback onStickersClickListener;
  final VoidCallback onUndoListener;
  final VoidCallback onSpeedClickListener;
  final VoidCallback onShapeClickListener;
  final VoidCallback onSave;
  final FlutterStoryEditorController controller;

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

class _TopViewState extends State<TopView> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
        padding: EdgeInsets.zero,
        scrollDirection: Axis.vertical,
        child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            child: BackdropFilter(
                filter: ImageFilter.blur(
                    sigmaX: AppEffects.activeBlurSigma * 0.5,
                    sigmaY: AppEffects.activeBlurSigma * 0.5),
                child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.glassFill,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      border:
                          Border.all(color: AppColors.glassBorder, width: 1),
                    ),
                    child: Column(spacing: 16, children: [
                      _buildToolIcon(
                        icon: Icons.cut,
                        mode: StoryEditingModes.trim,
                        onTap: widget.onTrimClickListener,
                      ),
                      _buildToolIcon(
                        icon: Icons.filter,
                        mode: StoryEditingModes.filters,
                        onTap: widget.onFilterclickListener,
                      ),
                      _buildToolIcon(
                        icon: Icons.shape_line_outlined,
                        mode: StoryEditingModes.shape,
                        onTap: widget.onShapeClickListener,
                      ),
                      _buildToolIcon(
                        icon: Icons.video_settings,
                        mode: StoryEditingModes.speed,
                        onTap: widget.onSpeedClickListener,
                      ),
                      _buildToolIcon(
                        icon: Icons.emoji_emotions_outlined,
                        mode: StoryEditingModes.stickers,
                        onTap: widget.onStickersClickListener,
                      ),
                      GestureDetector(
                        onTap: widget.onTextClickListener,
                        child: const Icon(
                          Icons.title,
                          size: 22,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      GestureDetector(
                        onTap: widget.onUndoListener,
                        child: const Icon(
                          Icons.undo,
                          size: 22,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ])))));
  }

  Widget _buildToolIcon({
    required IconData icon,
    required StoryEditingModes mode,
    required VoidCallback onTap,
  }) {
    final isActive = widget.controller.editingModeSelected == mode;
    return GestureDetector(
      onTap: onTap,
      child: Icon(
        icon,
        size: 22,
        color: isActive ? AppColors.primary : AppColors.textPrimary,
      ),
    );
  }
}
