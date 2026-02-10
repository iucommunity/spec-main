import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/video_service.dart';
import 'package:flutter/material.dart';
import 'package:rtmp_broadcaster/camera.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class LiveVideoRecord extends StatefulWidget {
  final Map<String, dynamic> setting;
  const LiveVideoRecord({super.key, required this.setting});
  @override
  _LiveVideoRecordState createState() => _LiveVideoRecordState();
}

void logError(String code, String message) =>
    print('Error: $code\nError Message: $message');

class _LiveVideoRecordState extends State<LiveVideoRecord>
    with WidgetsBindingObserver {
  CameraController? controller;
  String? imagePath;
  String? videoPath;
  String? url;
  VideoPlayerController? videoController;
  VoidCallback? videoPlayerListener;
  bool enableAudio = true;
  bool useOpenGL = true;
  List<CameraDescription> cameras = [];

  bool get isStreaming => controller?.value.isStreamingVideoRtmp ?? false;
  bool isVisible = true;

  bool get isControllerInitialized => controller?.value.isInitialized ?? false;
  bool get isStreamingVideoRtmp =>
      controller?.value.isStreamingVideoRtmp ?? false;
  bool get isStreamingPaused => controller?.value.isStreamingPaused ?? false;
  int currentCameraIndex = -1;

  String? videoId;
  bool isStartingOrEnding = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Fetch the available cameras before initializing the app.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        cameras = await availableCameras();
        if (cameras.isNotEmpty) currentCameraIndex = 0;
        onNewCameraSelected(cameras[currentCameraIndex]);
        setState(() {});
      } on CameraException catch (e) {
        logError(e.code, e.description ?? "No description found");
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();
    disposeInteranl();
    super.dispose();
  }

  void disposeInteranl() async {
    print('------dispoe');
    await stopVideoStreaming();
    await controller?.dispose();
    print('-----finished');
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    // App state changed before we got the chance to initialize.
    if (controller == null || !isControllerInitialized) {
      return;
    }
    if (state == AppLifecycleState.paused) {
      isVisible = false;
      if (isStreaming) {
        await pauseVideoStreaming();
      }
    } else if (state == AppLifecycleState.resumed) {
      isVisible = true;
      if (controller != null) {
        if (isStreaming) {
          await resumeVideoStreaming();
        } else {
          onNewCameraSelected(controller!.description);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          middle: Text("Live Recording"),
        ),
        child: SafeArea(
            child: Padding(
          padding: EdgeInsetsGeometry.all(24),
          child: Column(
            children: [
              Expanded(
                  child: Column(children: [
                Expanded(
                    child: Padding(
                  padding: const EdgeInsets.all(1.0),
                  child: Center(
                    child: _cameraPreviewWidget(),
                  ),
                )),
                _captureControlRowWidget(),
              ]))
            ],
          ),
        )));
  }

  /// Display camera preview (or a message if the preview is not available).
  Widget _cameraPreviewWidget() {
    if (controller == null || !isControllerInitialized) {
      return const Text(
        'Tap a camera',
        style: TextStyle(
          color: Colors.white,
          fontSize: 24.0,
          fontWeight: FontWeight.w900,
        ),
      );
    }
    return Stack(children: [
      AspectRatio(
          aspectRatio: controller!.value.aspectRatio,
          child: CameraPreview(
            controller!,
          )),
      if (controller != null &&
          controller!.value.isInitialized! &&
          controller!.value.isStreamingVideoRtmp!)
        Positioned(
          top: 16,
          left: 16,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 6, 20, 7),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                    colors: [Color(0xFF0038F5), ColorConstants.green])),
            child: Row(spacing: 2, children: [
              Padding(
                  padding: const EdgeInsets.all(5.47),
                  child: Container(
                      width: 3.06,
                      height: 3.06,
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle, color: Colors.white))),
              Text("Live", style: TextStyles.s13w500)
            ]),
          ),
        )
    ]);
  }

  /// Display the control bar with buttons to take pictures and record videos.
  Widget _captureControlRowWidget() {
    final CameraController? cameraController = controller;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: <Widget>[
        IconButton(
          icon: cameraController != null &&
                  cameraController.value.isRecordingPaused
              ? const Icon(Icons.play_circle_outline_rounded)
              : const Icon(Icons.pause_circle_outline_rounded),
          iconSize: 30,
          disabledColor: Colors.grey,
          onPressed: cameraController != null &&
                  cameraController.value.isInitialized! &&
                  cameraController.value.isRecordingVideo!
              ? (cameraController.value.isRecordingPaused)
                  ? onResumeStreamingButtonPressed
                  : onPauseStreamingButtonPressed
              : null,
        ),
        GestureDetector(
            onTap: cameraController != null &&
                    cameraController.value.isInitialized!
                ? (cameraController.value.isRecordingVideo!
                    ? onStopStreamingButtonPressed
                    : onVideoStreamingButtonPressed)
                : null,
            child: Stack(alignment: Alignment.center, children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                    color: Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: ColorConstants.primaryBlue, width: 2)),
              ),
              cameraController != null &&
                      cameraController.value.isInitialized! &&
                      cameraController.value.isRecordingVideo!
                  ? Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                          color: ColorConstants.primaryBlue,
                          borderRadius: BorderRadius.circular(8)))
                  : Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                          color: ColorConstants.primaryBlue,
                          shape: BoxShape.circle),
                    ),
            ])),
        IconButton(
          iconSize: 30,
          onPressed: cameraController != null
              ? () {
                  controller = null;
                  currentCameraIndex =
                      (currentCameraIndex + 1) % cameras.length;

                  onNewCameraSelected(cameras[currentCameraIndex]);
                }
              : null,
          icon: Icon(Icons.autorenew),
        )
      ],
    );
  }

  String timestamp() => DateTime.now().millisecondsSinceEpoch.toString();

  void showInSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void onNewCameraSelected(CameraDescription? cameraDescription) async {
    if (cameraDescription == null) return;

    if (controller != null) {
      await stopVideoStreaming();
      await controller?.dispose();
    }
    controller = CameraController(
      cameraDescription,
      ResolutionPreset.medium,
      enableAudio: enableAudio,
      androidUseOpenGL: useOpenGL,
    );

    // If the controller is updated then update the UI.
    controller!.addListener(() async {
      if (mounted) setState(() {});

      if (controller != null) {
        if (controller!.value.hasError) {
          showInSnackBar('Camera error ${controller!.value.errorDescription}');
          await stopVideoStreaming();
        } else {
          try {
            final Map<dynamic, dynamic> event =
                controller!.value.event as Map<dynamic, dynamic>;
            print('Event $event');
            final String eventType = event['eventType'] as String;
            if (isVisible && isStreaming && eventType == 'rtmp_retry') {
              // showInSnackBar('BadName received, endpoint in use.');
              // await stopVideoStreaming();
            }
          } catch (e) {
            print(e);
          }
        }
      }
    });

    try {
      await controller?.initialize();
    } on CameraException catch (e) {
      print(e);
      // _showCameraException(e);
    }

    if (mounted) {
      setState(() {});
    }
  }

  void onVideoStreamingButtonPressed() async {
    if (isStartingOrEnding) return;
    isStartingOrEnding = true;
    try {
      final result = await VideoService.createVideo(
          widget.setting['description'],
          widget.setting['allowComments'],
          widget.setting['whoCanSee'],
          allowedUsers: widget.setting['allowedUsers'],
          eventId: widget.setting['eventId'],
          isLive: true);
      videoId = result['docId'];
      startVideoStreaming(result['stream_key'], result['srt_passphrase'])
          .then((String? url) {
        if (mounted) setState(() {});
        print('-------------${controller!.value.isStreamingVideoRtmp}');
        // showInSnackBar('Streaming video to $url');
        WakelockPlus.enable();
      });
    } catch (e) {
      print('-----------${e}');
      AppHelper.showAlert(
          context: context, content: 'Failed to initialize live streaming');
    } finally {
      isStartingOrEnding = false;
    }
  }

  void onStopStreamingButtonPressed() async {
    if (isStartingOrEnding) return;
    isStartingOrEnding = true;
    try {
      await stopVideoStreaming();
      if (mounted) setState(() {});
      Navigator.pop(context);
    } catch (e) {
    } finally {
      isStartingOrEnding = false;
    }
  }

  void onPauseStreamingButtonPressed() {
    pauseVideoStreaming().then((_) {
      if (mounted) setState(() {});
      showInSnackBar('Video streaming paused');
    });
  }

  void onResumeStreamingButtonPressed() {
    resumeVideoStreaming().then((_) {
      if (mounted) setState(() {});
      showInSnackBar('Video streaming resumed');
    });
  }

  Future<String?> startVideoStreaming(
      String streamKey, String passPhrase) async {
    // await stopVideoStreaming();
    if (controller == null) {
      return null;
    }
    if (!isControllerInitialized) {
      showInSnackBar('Error: select a camera first.');
      return null;
    }

    if (controller?.value.isStreamingVideoRtmp ?? false) {
      return null;
    }
    print('-----------${streamKey} $passPhrase');
    // Open up a dialog for the url
    String myUrl = "rtmp://global-live.mux.com:5222/app/$streamKey";

    try {
      url = myUrl;
      await controller!.startVideoStreaming(url!);
    } on CameraException catch (e) {
      _showCameraException(e);
      return null;
    }
    return url;
  }

  Future<void> stopVideoStreaming() async {
    if (controller == null || !isControllerInitialized) {
      return;
    }
    try {
      await controller!.stopVideoStreaming();
      if (videoId != null) {
        await VideoService.stopLiveStreaming(videoId!);
      }
    } on CameraException catch (e) {
      _showCameraException(e);
    }
  }

  Future<void> pauseVideoStreaming() async {
    if (!isStreamingVideoRtmp) {
      return null;
    }

    try {
      await controller!.pauseVideoStreaming();
    } on CameraException catch (e) {
      _showCameraException(e);
      rethrow;
    }
  }

  Future<void> resumeVideoStreaming() async {
    if (!isStreamingVideoRtmp) {
      return null;
    }

    try {
      await controller!.resumeVideoStreaming();
    } on CameraException catch (e) {
      _showCameraException(e);
      rethrow;
    }
  }

  void _showCameraException(CameraException e) {
    logError(e.code, e.description ?? "No description found");
    showInSnackBar(
        'Error: ${e.code}\n${e.description ?? "No description found"}');
  }
}
