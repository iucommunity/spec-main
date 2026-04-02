library flutter_story_editor;

import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/core/utils/platform_helper.dart';
import 'package:spectraven/design/tokens.dart';

// Conditional imports for FFmpeg (not available on iOS simulator)
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit_config.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';

import 'package:go_router/go_router.dart';

import 'package:spectraven/common/widgets/story_editor/src/const/const.dart';
import 'package:spectraven/common/widgets/story_editor/src/const/filters.dart';
import 'package:spectraven/common/widgets/story_editor/src/controller/controller.dart';
import 'package:spectraven/common/widgets/story_editor/src/utils/utils.dart';
import 'package:spectraven/common/widgets/story_editor/src/views/main_control_views/filters_view.dart';
import 'package:spectraven/common/widgets/story_editor/src/views/main_control_views/trimmer_view.dart';
import 'package:spectraven/common/widgets/video_trimmer/src/trimmer.dart';

import 'package:spectraven/features/video_feed/upload_video/export_result.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_carousel_widget/flutter_carousel_widget.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'src/enums/story_editing_modes.dart';
import 'src/views/main_control_views/main_controls_view.dart';
import 'src/views/sticker_control_views/sticker_control_view.dart';
import 'src/widgets/draggable_sticker_widget.dart';
import 'src/widgets/draggable_text_widget.dart';

class FlutterStoryEditor extends StatefulWidget {
  final XFile video; // Holds the files selected for editing.
  final FlutterStoryEditorController
      controller; // Custom controller for managing editor state.
  final String? eventId;
  final String? eventName;
  const FlutterStoryEditor(
      {super.key,
      required this.video,
      required this.controller,
      this.eventId,
      this.eventName});

  @override
  State<FlutterStoryEditor> createState() => _FlutterStoryEditorState();
}

class _FlutterStoryEditorState extends State<FlutterStoryEditor> {
  // List to keep track of edit actions for undo functionality.
  List<EditAction> editActions = [];
  // textList to store Text for each .
  ValueNotifier<List<DraggableTextWidget>> textList =
      ValueNotifier<List<DraggableTextWidget>>([]);
  // stickersList to store Stickers for each .
  ValueNotifier<List<DraggableStickerWidget>> stickersList =
      ValueNotifier<List<DraggableStickerWidget>>([]);

  final Trimmer _trimmer =
      Trimmer(); // Trimmer instance for handling video operations.

  List<double> selectedFilter =
      Consts.filters[0]; // Stores filters applied to each story .
  bool isSaving = false; // Flag to indicate save operation is in progress.
  bool isKeyboardFocused = false; // Tracks the keyboard visibility state.
  double speed = 1.0;
  late StreamSubscription<bool>
      keyboardSubscription; // Subscription to keyboard visibility changes.
  final _isExporting = ValueNotifier<bool>(false);
  final _exportingProgress = ValueNotifier<double>(0.0);
  final GlobalKey<TrimmerViewState> key = GlobalKey<TrimmerViewState>();
  int shapeIndex = 0;
  @override
  void dispose() {
    /// Cleans up resources and controllers on widget disposal.
    keyboardSubscription.cancel();
    _isExporting.dispose();
    _exportingProgress.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Listening to keyboard visibility

    var keyboardVisibilityController = KeyboardVisibilityController();

    keyboardSubscription =
        keyboardVisibilityController.onChange.listen((bool visible) {
      setState(() {
        isKeyboardFocused = visible;
      });
    });
  }

  Widget _buildSpeedControl() {
    return Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [0.5, 1, 2, 3, 4].map((val) {
          final isActive = speed == val;
          return GestureDetector(
              onTap: () {
                setState(() {
                  speed = val.toDouble();
                  _trimmer.setPlaybackSpeed(speed);
                });
              },
              child: AnimatedContainer(
                  duration: AppDurations.fast,
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isActive ? AppGradients.primary : null,
                    color: isActive ? null : Colors.transparent,
                    border: isActive
                        ? null
                        : Border.all(
                            color: AppColors.glassBorder, width: 1),
                    boxShadow: isActive ? AppEffects.glowShadow : null,
                  ),
                  child: Text("${val}x",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            isActive ? FontWeight.w700 : FontWeight.w500,
                        color: isActive
                            ? Colors.white
                            : AppColors.textSecondary,
                        decoration: TextDecoration.none,
                      ))));
        }).toList());
  }

  Widget _buildShapeControl() {
    return FlutterCarousel(
        items: List<int>.generate(6, (ind) => ind)
            .map((index) => GestureDetector(
                onTap: () {
                  setState(() {
                    shapeIndex = index;
                  });
                },
                child: SvgPicture.asset(
                    'assets/images/shape$index${shapeIndex == index ? '_selected' : ''}.svg')))
            .toList(),
        options: CarouselOptions(
          height: 78,
          showIndicator: false,
          viewportFraction: 0.2,
          enableInfiniteScroll: true,
          onPageChanged: (index, reason) {
            setState(() {
              shapeIndex = index;
            });
          },
        ));
  }

  Future<String> loadImageFromAssets(String assetPath, String fileName) async {
    final byteData = await rootBundle.load(assetPath);
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/$fileName');
    await file.writeAsBytes(byteData.buffer.asUint8List());
    return file.path;
  }

  void onError(e, s) {
    log("$e");
  }

  void onCompleted(String path) {
    _isExporting.value = false;
    if (!mounted) return;
    context.push('/post_video', extra: {
      'videoPath': path,
      'eventId': widget.eventId,
      'eventName': widget.eventName,
    });
  }

  String formatter(Duration duration) =>
      duration.inMinutes.remainder(60).toString().padLeft(2, '0') +
      ':' +
      duration.inSeconds.remainder(60).toString().padLeft(2, '0') +
      '.' +
      duration.inMilliseconds.remainder(60).toString().padRight(3, '0');
  List<double> convert(List<double> matrix) {
    List<double> newMatrix = List.from(matrix);
    newMatrix.removeAt(19);
    newMatrix.removeAt(14);
    newMatrix.removeAt(9);
    newMatrix.removeAt(4);
    return newMatrix;
  }

  void _exportVideo() async {
    // Dismiss text editing mode so the text UI controls are not captured in the export
    widget.controller.setStoryEditingModeSelected = StoryEditingModes.none;
    FocusManager.instance.primaryFocus?.unfocus();
    // Allow the UI to rebuild without the text controls before capturing
    await Future.delayed(const Duration(milliseconds: 100));

    // FFmpeg is not available on iOS simulator - show message and return original
    if (!PlatformHelper.isFFmpegAvailable) {
      log('FFmpeg not available on iOS simulator - using original video');
      // On simulator, just navigate with original video (no processing)
      if (!mounted) return;
      context.push('/post_video', extra: {
        'videoPath': widget.video.path,
        'eventId': widget.eventId,
        'eventName': widget.eventName,
      });
      return;
    }

    _exportingProgress.value = 0;
    _isExporting.value = true;

    final maskImagePath = await loadImageFromAssets(
      'assets/masks/shape$shapeIndex.png',
      'mask_image',
    );
    final file = await convertWidgetToImage(key.currentState!.getObjectsKey());

    final outputPath =
        '${(await getApplicationDocumentsDirectory()).path}/result.mp4';

    final videoSize = _trimmer.videoPlayerController!.value.size;
    final vw = videoSize.width.toInt();
    final vh = videoSize.height.toInt();

    // Helper for safe atempo chain (FFmpeg supports 0.5..2.0 per atempo)
    String buildAtempoFilters(double factor) {
      if (factor <= 0) factor = 1;
      final parts = <double>[];
      double remaining = factor;
      while (remaining < 0.5) {
        parts.add(0.5);
        remaining /= 0.5;
      }
      while (remaining > 2.0) {
        parts.add(2.0);
        remaining /= 2.0;
      }
      parts.add(double.parse(remaining.toStringAsPrecision(6)));
      return parts.map((p) => 'atempo=${p.toString()}').join(',');
    }

    final List<String> filterParts = [];

    // Video speed: use setpts; setpts=PTS is identity but keeps label consistent
    if (speed != 1) {
      final setptsFactor = (1 / speed).toString();
      filterParts.add('[0:v]setpts=$setptsFactor*PTS[spedup_video]');
    } else {
      filterParts.add('[0:v]setpts=PTS[spedup_video]');
    }

    // Audio speed
    if (speed != 1) {
      final atempoChain = buildAtempoFilters(1 / speed);
      filterParts.add('[0:a]$atempoChain[audio_spedup]');
    } else {
      filterParts.add('[0:a]anull[audio_spedup]');
    }

    // Mask handling -> produce [base_video]
    if (shapeIndex > 0) {
      // scale mask to video size and merge alpha
      filterParts.add('[1:v]format=rgba,scale=$vw:$vh[mask_rgba]');
      filterParts.add('[spedup_video]format=rgba[video_rgba]');
      filterParts.add('[video_rgba][mask_rgba]alphamerge[video_masked]');
      filterParts.add('[video_masked]format=yuv420p[base_video]');
    } else {
      filterParts.add('[spedup_video]format=yuv420p[base_video]');
    }

    // Color filter (or copy)
    if (const ListEquality().equals(selectedFilter, noFiler)) {
      filterParts.add('[base_video]copy[filtered_video]');
    } else {
      final mixer = convert(selectedFilter).join(':');
      filterParts.add('[base_video]colorchannelmixer=$mixer[filtered_video]');
    }

    // Overlay objects/stickers/text (input #2). Scale overlay directly to vw x vh to avoid scale2ref.
    final bool hasObjects =
        !(textList.value.isEmpty && stickersList.value.isEmpty);
    if (hasObjects && file != null) {
      // Convert overlay to rgba and scale to video resolution (explicit vw x vh)
      filterParts.add('[2:v]format=rgba,scale=$vw:$vh[overlay_img]');
      // Overlay overlay_img onto filtered_video
      filterParts.add(
          '[filtered_video][overlay_img]overlay=0:0:shortest=1[final_out]');
    } else {
      filterParts.add('[filtered_video]copy[final_out]');
    }

    final filter = filterParts.join(';');

    final start = formatter(key.currentState!.getStart());
    final end = formatter(key.currentState!.getEnd());

    final sb = StringBuffer();
    sb.write('-y -ss $start -to $end ');
    sb.write('-i ${widget.video.path} ');
    sb.write('-i $maskImagePath ');
    if (file != null) {
      sb.write('-loop 1 -i ${file.path} ');
    }

    final command =
        '${sb.toString()} -filter_complex \'$filter\' -map "[final_out]" -map "[audio_spedup]" -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart $outputPath';

    debugPrint('ffmpeg command: $command');

    FFmpegKit.executeAsync(
      command,
      (session) async {
        final state =
            FFmpegKitConfig.sessionStateToString(await session.getState());
        final code = await session.getReturnCode();

        if (ReturnCode.isSuccess(code)) {
          onCompleted(outputPath);
        } else {
          onError(
            Exception(
              'FFmpeg process exited with state $state and return code $code.\n${await session.getOutput()}',
            ),
            StackTrace.current,
          );
          return;
        }
      },
      null,
      (stats) {
        try {
          final double progressValue =
              stats.getTime().toInt() / key.currentState!.getDuration();
          _exportingProgress.value = progressValue.clamp(0.0, 1.0);
        } catch (e) {
          _exportingProgress.value = 0.0;
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        decoration: const BoxDecoration(gradient: AppGradients.background),
        child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
                child: ValueListenableBuilder(
                    valueListenable: stickersList,
                    builder: (context, stickerListValue, child) {
                      return ValueListenableBuilder(
                        valueListenable: textList,
                        builder: (context, textListValue, child) {
                          return ValueListenableBuilder(
                            valueListenable:
                                widget.controller.editingModeNotifier,
                            builder: (BuildContext context,
                                StoryEditingModes mode, Widget? child) {
                              return Column(children: [
                                // ── Top bar: back + title ──
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  child: Row(children: [
                                    IconButton(
                                      onPressed: () =>
                                          Navigator.of(context).pop(),
                                      icon: const Icon(
                                          Icons.arrow_back_ios_new_rounded,
                                          color: AppColors.textPrimary,
                                          size: 20),
                                    ),
                                    const Spacer(),
                                    const Spacer(),
                                  ]),
                                ),

                                // ── Video preview area ──
                                Expanded(
                                    child: Stack(children: [
                                  Align(
                                      alignment: Alignment.bottomCenter,
                                      child: Material(
                                          color: Colors.transparent,
                                          child: TrimmerView(
                                              key: key,
                                              selectedFilter: selectedFilter,
                                              shapeIndex: shapeIndex,
                                              trimmer: _trimmer,
                                              trimOnAdjust: false,
                                              stickerList: stickerListValue,
                                              textList: textListValue,
                                              show: widget.controller
                                                      .editingModeSelected ==
                                                  StoryEditingModes.trim,
                                              onTrimCompleted: (file) async {},
                                              file: widget.video))),

                                  // ── Right-side tool icons ──
                                  if (widget.controller.editingModeSelected !=
                                      StoryEditingModes.text)
                                    Align(
                                        alignment: Alignment.centerRight,
                                        child: MainControlsView(
                                            stickerList: stickerListValue,
                                            onStickersClickListener: () {
                                              widget.controller
                                                      .setStoryEditingModeSelected =
                                                  StoryEditingModes.stickers;
                                            },
                                            textList: textListValue,
                                            isFocused: isKeyboardFocused,
                                            onTextClickListener: () {
                                              widget.controller
                                                      .setStoryEditingModeSelected =
                                                  StoryEditingModes.text;

                                              setState(() {
                                                final draggableText =
                                                    DraggableTextWidget(
                                                  controller: widget.controller,
                                                  textList: textList.value,
                                                  key: UniqueKey(),
                                                );

                                                textList.value
                                                    .add(draggableText);

                                                editActions.add(EditAction(
                                                    item: draggableText,
                                                    type: 'text'));
                                              });
                                            },
                                            onUndoListener: () {
                                              if (editActions.isNotEmpty) {
                                                EditAction lastAction =
                                                    editActions.removeLast();
                                                setState(() {
                                                  switch (lastAction.type) {
                                                    case 'text':
                                                      textListValue.remove(
                                                          lastAction.item);
                                                      break;
                                                    case 'sticker':
                                                      stickerListValue.remove(
                                                          lastAction.item);
                                                      break;
                                                  }
                                                });
                                              }
                                            },
                                            onSave: _exportVideo,
                                            selectedFilter: selectedFilter,
                                            video: widget.video,
                                            controller: widget.controller)),

                                  // ── Bottom panels (filters / speed / shape / stickers) ──
                                  if (widget.controller.editingModeSelected !=
                                          StoryEditingModes.none &&
                                      widget.controller.editingModeSelected !=
                                          StoryEditingModes.trim &&
                                      widget.controller.editingModeSelected !=
                                          StoryEditingModes.text)
                                    Positioned(
                                        left: 0,
                                        right: 0,
                                        bottom: 0,
                                        child: ClipRRect(
                                            borderRadius:
                                                const BorderRadius.vertical(
                                              top: Radius.circular(
                                                  AppRadii.xl),
                                            ),
                                            child: BackdropFilter(
                                                filter: ImageFilter.blur(
                                                    sigmaX: AppEffects
                                                        .activeBlurSigma,
                                                    sigmaY: AppEffects
                                                        .activeBlurSigma),
                                                child: Container(
                                                    padding:
                                                        const EdgeInsets.all(
                                                            20),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          AppColors.glassFill,
                                                      border: Border(
                                                          top: BorderSide(
                                                              color: AppColors
                                                                  .glassBorder,
                                                              width: 1)),
                                                    ),
                                                    child: widget.controller
                                                                .editingModeSelected ==
                                                            StoryEditingModes
                                                                .filters
                                                        ? FiltersView(
                                                            selectedFilter:
                                                                selectedFilter,
                                                            onFilterChange:
                                                                (filter) {
                                                              setState(() {
                                                                selectedFilter =
                                                                    filter;
                                                              });
                                                            })
                                                        : widget.controller
                                                                    .editingModeSelected ==
                                                                StoryEditingModes.speed
                                                            ? _buildSpeedControl()
                                                            : widget.controller.editingModeSelected == StoryEditingModes.shape
                                                                ? _buildShapeControl()
                                                                : widget.controller.editingModeSelected == StoryEditingModes.stickers
                                                                    ? StickerControlView(
                                                                        controller: widget.controller,
                                                                        onStickerClickListener: (stickerPath) {
                                                                          widget
                                                                              .controller
                                                                              .setStoryEditingModeSelected = StoryEditingModes.none;
                                                                          setState(
                                                                              () {
                                                                            final draggableSticker =
                                                                                DraggableStickerWidget(
                                                                              stickerPath: stickerPath,
                                                                              key: UniqueKey(),
                                                                            );

                                                                            stickersList.value.add(
                                                                              draggableSticker,
                                                                            );

                                                                            editActions.add(EditAction(
                                                                                item: draggableSticker,
                                                                                type: 'sticker'));
                                                                          });
                                                                        })
                                                                    : const SizedBox())))),

                                  // ── Export progress overlay ──
                                  ValueListenableBuilder(
                                      valueListenable: _isExporting,
                                      builder: (_, bool isExporting,
                                              Widget? child) =>
                                          isExporting
                                              ? Positioned.fill(
                                                  child: ClipRRect(
                                                  child: BackdropFilter(
                                                      filter: ImageFilter.blur(
                                                          sigmaX: 8,
                                                          sigmaY: 8),
                                                      child: Container(
                                                          color: AppColors
                                                              .background
                                                              .withValues(
                                                                  alpha: 0.6),
                                                          alignment:
                                                              Alignment.center,
                                                          child: Container(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .all(
                                                                      AppSpacing
                                                                          .xxxl),
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: AppColors
                                                                    .glassFillLight,
                                                                borderRadius:
                                                                    AppRadii
                                                                        .cardBorder,
                                                                border: Border.all(
                                                                    color: AppColors
                                                                        .glassBorder),
                                                              ),
                                                              child: Column(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .min,
                                                                children: [
                                                                  ValueListenableBuilder(
                                                                    valueListenable:
                                                                        _exportingProgress,
                                                                    builder: (_,
                                                                            double
                                                                                value,
                                                                            __) =>
                                                                        Column(
                                                                      mainAxisSize:
                                                                          MainAxisSize
                                                                              .min,
                                                                      children: [
                                                                        SizedBox(
                                                                          width:
                                                                              48,
                                                                          height:
                                                                              48,
                                                                          child: CircularProgressIndicator(
                                                                              value: value > 0 ? value : null,
                                                                              strokeWidth: 3,
                                                                              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                                                                              backgroundColor: AppColors.glassBorder),
                                                                        ),
                                                                        const SizedBox(
                                                                            height:
                                                                                AppSpacing.lg),
                                                                        Text(
                                                                          'Exporting ${(value * 100).ceil()}%',
                                                                          style:
                                                                              const TextStyle(
                                                                            fontSize:
                                                                                14,
                                                                            fontWeight:
                                                                                FontWeight.w500,
                                                                            color:
                                                                                AppColors.textSecondary,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ],
                                                              )))),
                                                ))
                                              : const SizedBox.shrink()),
                                ])),

                                // ── Bottom Continue button ──
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                      20, 12, 20, 8),
                                  child: SizedBox(
                                    width: double.infinity,
                                    height: 52,
                                    child: GestureDetector(
                                      onTap: _exportVideo,
                                      child: Container(
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          gradient: AppGradients.primary,
                                          borderRadius: AppRadii.pillBorder,
                                          boxShadow: AppEffects.glowShadow,
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Continue',
                                              style: TextStyle(
                                                color: AppColors.textOnPrimary,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            SizedBox(width: 8),
                                            Icon(
                                                Icons
                                                    .arrow_forward_rounded,
                                                color:
                                                    AppColors.textOnPrimary,
                                                size: 20),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ]);
                            },
                          );
                        },
                      );
                    }))));
  }
}

// EditAction item to handle undo action.
class EditAction {
  final dynamic item;
  final String type;

  EditAction({required this.item, required this.type});
}
