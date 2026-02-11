import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

class VideoViewer extends StatefulWidget {
  final String playbackId;
  final String videoId;
  final bool shouldPlay;
  final bool showLive;
  const VideoViewer(
      {super.key,
      required this.playbackId,
      required this.videoId,
      required this.showLive,
      required this.shouldPlay});

  @override
  State<VideoViewer> createState() => _VideoViewerState();
}

class _VideoViewerState extends State<VideoViewer> with WidgetsBindingObserver {
  VideoPlayerController? controller;
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // App is in the background
      if (controller != null) controller!.pause();
      print('--------paused');
    } else if (state == AppLifecycleState.resumed) {
      if (controller != null) controller!.play();
      print('--------resume');
    }
  }

  initialize() async {
    try {
      // final token = await VideoService.getAccessToken(widget.videoId);
      controller = VideoPlayerController.networkUrl(
          Uri.parse('https://stream.mux.com/${widget.playbackId}.m3u8'))
        ..initialize().then((_) {
          print('--initialized');
          if (widget.showLive) {
            if (widget.shouldPlay) controller?.play();
          } else {
            controller!.setLooping(true);
            if (widget.shouldPlay) controller!.play();
          }
          if (mounted) {
            setState(() {});
          }
        }).onError((PlatformException e, stack) {
          // controller!.dispose();
          // if (e.message!.contains('Source error')) {
          //   initialize();
          // }
        });
    } catch (e) {
      AppHelper.showAlert(context: context, content: 'Failed to load video');
    }
  }

  @override
  void didUpdateWidget(covariant VideoViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shouldPlay != oldWidget.shouldPlay) {
      if (widget.shouldPlay) {
        if (controller == null || controller!.value.isPlaying) return;
        controller?.play();
      } else {
        if (controller == null || !controller!.value.isPlaying) return;
        controller?.pause();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return controller == null || !controller!.value.isInitialized
        ? const LoadingOverlay()
        : GestureDetector(
            onTap: () {
              if (widget.showLive) return;
              if (controller!.value.isPlaying) {
                controller!.pause();
              } else {
                controller!.play();
              }
            },
            child: SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: controller!.value.size.width,
                  height: controller!.value.size.height,
                  child: VideoPlayer(controller!),
                ),
              ),
            ),
          );
  }
}
