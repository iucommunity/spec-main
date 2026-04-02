import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/masked_video.dart';

import 'package:spectraven/common/widgets/story_editor/src/theme/style.dart';
import 'package:spectraven/common/widgets/story_editor/src/widgets/draggable_sticker_widget.dart';
import 'package:spectraven/common/widgets/story_editor/src/widgets/draggable_text_widget.dart';
import 'package:spectraven/common/widgets/video_trimmer/video_trimmer.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

// TrimmerView is a StatefulWidget that provides a video trimming interface.
class TrimmerView extends StatefulWidget {
  final XFile file; // File to be trimmed.
  final Function(File)
      onTrimCompleted; // Callback function after trim is completed.
  final bool? trimOnAdjust; // If true, trims the video as adjustments are made.
  final List<DraggableTextWidget>
      textList; // List of text widgets added to the current story.
  final List<DraggableStickerWidget>
      stickerList; // List of sticker widgets added to the current story.
  final bool show;
  final Trimmer trimmer;
  final int shapeIndex;
  final List<double> selectedFilter;
  // Constructor for initializing TrimmerView with required parameters.
  const TrimmerView({
    super.key,
    required this.file,
    this.show = false,
    required this.onTrimCompleted,
    required this.selectedFilter,
    required this.stickerList,
    required this.textList,
    required this.trimmer,
    required this.shapeIndex,
    this.trimOnAdjust = false,
  });

  @override
  TrimmerViewState createState() => TrimmerViewState();
}

// State class for TrimmerView, handling video loading, trimming, and UI interactions.
class TrimmerViewState extends State<TrimmerView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive =>
      true; // Ensures state is kept when swiping between tabs.

  double _startValue = 0.0; // Start position of the trim.
  double _endValue = 0.0; // End position of the trim.

  bool _isPlaying = false; // Indicates if the video is currently playing.
  bool _progressVisibility = false; // Shows or hides the progress indicator.
  Timer? _debounce; // Timer for debouncing trim operations.
  GlobalKey objectsKey = GlobalKey();
  GlobalKey getObjectsKey() {
    return objectsKey;
  }

  Duration getStart() {
    return Duration(milliseconds: _startValue.toInt());
  }

  Duration getEnd() {
    return Duration(milliseconds: _endValue.toInt());
  }

  double getDuration() {
    return _endValue - _startValue;
  }

  // Asynchronously trims the video and updates the UI on completion.
  Future<String?> _trimVideo() async {
    setState(() {
      _progressVisibility = true; // Show progress bar.
    });

    String? value;

    // Perform the trim operation and handle the result.
    await widget.trimmer
        .saveTrimmedVideo(
            startValue: _startValue,
            endValue: _endValue,
            onSave: (value) {
              widget
                  .onTrimCompleted(File(value!)); // Callback with the new file.
            })
        .then((value) {
      setState(() {
        _progressVisibility = false; // Hide progress bar.
      });
    });

    return value;
  }

  // Debounces the trim operation to avoid excessive processing.
  void _debounceTrim() {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _trimVideo();
    });
  }

  // Loads the video into the trimmer.
  void _loadVideo() {
    widget.trimmer.loadVideo(videoFile: File(widget.file.path)).then((d) {
      setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    _loadVideo(); // Initial video load.
  }

  @override
  void dispose() {
    widget.trimmer.dispose(); // Clean up the trimmer resources.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for keeping state alive.
    return Stack(
      children: [
        Stack(children: [
          // Displays the image with the selected filter applied.
          Align(
              alignment: Alignment.center,
              child: Stack(children: [
                ColorFiltered(
                    colorFilter: ColorFilter.matrix(widget.selectedFilter),
                    child: MaskedVideo(
                        image: AssetImage(
                            'assets/masks/shape${widget.shapeIndex}.png'),
                        child: widget.trimmer.videoPlayerController == null
                            ? Container()
                            : widget.trimmer.videoPlayerController!.value
                                    .isInitialized
                                ? SizedBox.expand(
                                    child: FittedBox(
                                      fit: BoxFit.cover,
                                      child: SizedBox(
                                        width: widget.trimmer.videoPlayerController!.value.size.width,
                                        height: widget.trimmer.videoPlayerController!.value.size.height,
                                        child: VideoPlayer(
                                            widget.trimmer.videoPlayerController!),
                                      ),
                                    ),
                                  )
                                : const Center(
                                    child: LoadingOverlay(),
                                  ))),
                Positioned.fill(
                    child: Stack(children: [
                  Align(
                      alignment: Alignment.center,
                      child: TextButton(
                        child: _isPlaying
                            ? Container()
                            : const Icon(
                                Icons.play_arrow,
                                size: 80.0,
                                color: Colors.white,
                              ),
                        onPressed: () async {
                          await widget.trimmer.videoPlaybackControl(
                            startValue: _startValue,
                            endValue: _endValue,
                          );
                          if (mounted) {
                            setState(() {
                              _isPlaying = false;
                            });
                          }
                        },
                      )),
                  RepaintBoundary(
                      key: objectsKey,
                      child: Stack(children: [
                        ...widget.stickerList.map((draggableStickerWidget) {
                          return draggableStickerWidget; // Render each sticker widget from the list.
                        }),

                        // Display draggable text widgets.
                        ...widget.textList.map((draggableTextWidget) {
                          return draggableTextWidget; // Render each text widget from the list.
                        })
                      ]))
                ]))
              ]))
        ]),
        Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Opacity(
                opacity: widget.show ? 1.0 : 0.0,
                child: IgnorePointer(
                    ignoring: !widget.show,
                    child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                        child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                            child: Container(
                                padding: const EdgeInsets.all(20),
                                color: const Color(0x8C232323),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.max,
                                  children: <Widget>[
                                    // Trim viewer and editor.
                                    Container(
                                      margin: const EdgeInsets.only(
                                          top: 30, left: 6, right: 6),
                                      child: Center(
                                        child: TrimViewer(
                                            showDuration: true,
                                            type: ViewerType.fixed,
                                            editorProperties:
                                                const TrimEditorProperties(),
                                            areaProperties:
                                                const TrimAreaProperties(),
                                            trimmer: widget.trimmer,
                                            viewerHeight: 100.0,
                                            maxVideoLength: const Duration(
                                                seconds: 30 * 60),
                                            onChangeStart: (value) =>
                                                _startValue = value,
                                            onChangeEnd: (value) {
                                              _endValue = value;
                                              widget.trimOnAdjust == true
                                                  ? _debounceTrim()
                                                  : null;
                                            },
                                            onChangePlaybackState: (value) {
                                              setState(
                                                  () => _isPlaying = value);
                                            }),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    // Controls for manual save and progress indicator.
                                    if (widget.trimOnAdjust == false)
                                      Visibility(
                                        visible: _progressVisibility,
                                        child: const LinearProgressIndicator(
                                          backgroundColor: tealColor,
                                        ),
                                      )
                                  ],
                                ))))))),
      ],
    );
  }
}
