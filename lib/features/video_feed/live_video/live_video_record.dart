import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/services/video_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:rtmp_broadcaster/camera.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class LiveVideoRecord extends StatefulWidget {
  final Map<String, dynamic> setting;
  const LiveVideoRecord({super.key, required this.setting});
  @override
  _LiveVideoRecordState createState() => _LiveVideoRecordState();
}

class _LiveVideoRecordState extends State<LiveVideoRecord>
    with WidgetsBindingObserver {
  CameraController? controller;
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

  // Live duration tracking
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _durationTimer;
  String _durationText = '00:00';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        cameras = await availableCameras();
        if (cameras.isNotEmpty) currentCameraIndex = 0;
        onNewCameraSelected(cameras[currentCameraIndex]);
        if (mounted) setState(() {});
      } on CameraException catch (e) {
        debugPrint('Camera error: ${e.code} - ${e.description}');
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();
    _durationTimer?.cancel();
    _stopwatch.stop();
    _disposeInternal();
    super.dispose();
  }

  void _disposeInternal() async {
    await stopVideoStreaming();
    await controller?.dispose();
  }

  void _startDurationTimer() {
    _stopwatch.reset();
    _stopwatch.start();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final elapsed = _stopwatch.elapsed;
      setState(() {
        _durationText =
            '${elapsed.inMinutes.toString().padLeft(2, '0')}:${(elapsed.inSeconds % 60).toString().padLeft(2, '0')}';
      });
    });
  }

  void _stopDurationTimer() {
    _durationTimer?.cancel();
    _stopwatch.stop();
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    if (controller == null || !isControllerInitialized) return;
    if (state == AppLifecycleState.paused) {
      isVisible = false;
      if (isStreaming) await pauseVideoStreaming();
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
    return AppScaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera preview (full screen)
          _buildCameraPreview(),

          // Top overlay — back button + live badge + timer
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    // Back button
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_back_rounded,
                            color: Colors.white, size: 22),
                      ),
                    ),
                    const Spacer(),

                    // Live badge + timer + attendee count
                    if (isStreaming) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF3050), Color(0xFFFF6B6B)],
                          ),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'LIVE',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          _durationText,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      if (widget.setting['eventId'] != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 10),
                          child: _buildAttendeeCountBadge(),
                        ),
                    ],

                    // Flip camera button
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: controller != null ? _flipCamera : null,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.flip_camera_ios_rounded,
                            color: Colors.white, size: 22),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Status text
                    if (!isStreaming && isControllerInitialized)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: Text(
                          'Tap to go live',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    // Control buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Pause/Resume
                        _buildControlButton(
                          icon: isStreamingPaused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          size: 48,
                          onTap: isStreaming
                              ? (isStreamingPaused
                                  ? _onResume
                                  : _onPause)
                              : null,
                          bgColor: Colors.black.withValues(alpha: 0.4),
                        ),

                        // Main record/stop button
                        _buildMainButton(),

                        // Placeholder for symmetry
                        const SizedBox(width: 48),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Loading overlay while starting/ending
          if (isStartingOrEnding)
            Container(
              color: Colors.black.withValues(alpha: 0.5),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: AppColors.primary),
                    const SizedBox(height: 16),
                    Text(
                      isStreaming
                          ? 'Ending stream...'
                          : 'Starting stream...',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    if (controller == null || !isControllerInitialized) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              SizedBox(height: 16),
              Text(
                'Initializing camera...',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: controller!.value.previewSize?.height ?? 1,
          height: controller!.value.previewSize?.width ?? 1,
          child: CameraPreview(controller!),
        ),
      ),
    );
  }

  Widget _buildMainButton() {
    final bool canTap = isControllerInitialized && !isStartingOrEnding;
    return GestureDetector(
      onTap: canTap
          ? (isStreaming
              ? _onStopStreaming
              : _onStartStreaming)
          : null,
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white,
            width: 4,
          ),
        ),
        padding: const EdgeInsets.all(4),
        child: AnimatedContainer(
          duration: AppDurations.fast,
          decoration: BoxDecoration(
            color: isStreaming ? AppColors.error : AppColors.error,
            shape: isStreaming ? BoxShape.rectangle : BoxShape.circle,
            borderRadius:
                isStreaming ? BorderRadius.circular(8) : null,
          ),
          width: isStreaming ? 28 : 60,
          height: isStreaming ? 28 : 60,
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required double size,
    VoidCallback? onTap,
    Color? bgColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: onTap != null ? 1.0 : 0.3,
        duration: AppDurations.fast,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: bgColor ?? Colors.black.withValues(alpha: 0.4),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: size * 0.5),
        ),
      ),
    );
  }

  void _flipCamera() {
    controller = null;
    currentCameraIndex = (currentCameraIndex + 1) % cameras.length;
    onNewCameraSelected(cameras[currentCameraIndex]);
  }

  void _onStartStreaming() => onVideoStreamingButtonPressed();
  void _onStopStreaming() => onStopStreamingButtonPressed();
  void _onPause() {
    pauseVideoStreaming().then((_) {
      if (mounted) setState(() {});
    });
  }

  void _onResume() {
    resumeVideoStreaming().then((_) {
      if (mounted) setState(() {});
    });
  }

  // ── Camera & Streaming Logic ──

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

    controller!.addListener(() async {
      if (mounted) setState(() {});
      if (controller != null && controller!.value.hasError) {
        debugPrint('Camera error: ${controller!.value.errorDescription}');
        await stopVideoStreaming();
      }
    });

    try {
      await controller?.initialize();
    } on CameraException catch (e) {
      debugPrint('Camera init error: ${e.code} - ${e.description}');
    }

    if (mounted) setState(() {});
  }

  void onVideoStreamingButtonPressed() async {
    if (isStartingOrEnding) return;
    setState(() => isStartingOrEnding = true);
    try {
      final result = await VideoService.createVideo(
          widget.setting['description'],
          widget.setting['allowComments'],
          widget.setting['whoCanSee'],
          allowedUsers: widget.setting['allowedUsers'],
          eventId: widget.setting['eventId'],
          isLive: true);
      videoId = result['docId'];
      await startVideoStreaming(
          result['stream_key'], result['srt_passphrase']);
      if (mounted) {
        setState(() {});
        _startDurationTimer();
      }
      WakelockPlus.enable();

      // Notify attendees that live stream has started (for online events)
      final eventId = widget.setting['eventId'];
      if (eventId != null) {
        try {
          await FirebaseFunctions.instance
              .httpsCallable('notifyLiveStreamStarted')
              .call({'eventId': eventId});
        } catch (e) {
          // Silently fail - notification is not critical to streaming
          debugPrint('⚠️ Failed to send live stream started notification: $e');
        }
      }
    } catch (e) {
      debugPrint('Live streaming error: $e');
      if (mounted) {
        AppHelper.showAlert(
            context: context,
            content: 'Failed to start live streaming. Please try again.');
      }
    } finally {
      if (mounted) setState(() => isStartingOrEnding = false);
    }
  }

  void onStopStreamingButtonPressed() async {
    if (isStartingOrEnding) return;
    setState(() => isStartingOrEnding = true);
    try {
      _stopDurationTimer();
      await stopVideoStreaming();
      if (mounted) {
        setState(() {});
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint('Stop streaming error: $e');
    } finally {
      if (mounted) setState(() => isStartingOrEnding = false);
    }
  }

  Future<void> startVideoStreaming(
      String streamKey, String passPhrase) async {
    if (controller == null || !isControllerInitialized) return;
    if (controller?.value.isStreamingVideoRtmp ?? false) return;

    String myUrl = "rtmp://global-live.mux.com:5222/app/$streamKey";
    try {
      await controller!.startVideoStreaming(myUrl);
    } on CameraException catch (e) {
      debugPrint('Streaming error: ${e.code} - ${e.description}');
      if (mounted) {
        AppHelper.showAlert(
            context: context, content: 'Failed to connect to streaming server');
      }
    }
  }

  Future<void> stopVideoStreaming() async {
    if (controller == null || !isControllerInitialized) return;
    try {
      await controller!.stopVideoStreaming();
      if (videoId != null) {
        await VideoService.stopLiveStreaming(videoId!);
      }
    } on CameraException catch (e) {
      debugPrint('Stop streaming error: ${e.code} - ${e.description}');
    }
  }

  Future<void> pauseVideoStreaming() async {
    if (!isStreamingVideoRtmp) return;
    try {
      await controller!.pauseVideoStreaming();
      _stopwatch.stop();
    } on CameraException catch (e) {
      debugPrint('Pause error: ${e.code} - ${e.description}');
    }
  }

  Future<void> resumeVideoStreaming() async {
    if (!isStreamingVideoRtmp) return;
    try {
      await controller!.resumeVideoStreaming();
      _stopwatch.start();
    } on CameraException catch (e) {
      debugPrint('Resume error: ${e.code} - ${e.description}');
    }
  }

  Widget _buildAttendeeCountBadge() {
    final eventId = widget.setting['eventId'] as String?;
    if (eventId == null) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.people_outline, color: Colors.white, size: 14),
                SizedBox(width: 4),
                Text(
                  '0',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          );
        }

        final eventData = snapshot.data!.data() as Map<String, dynamic>;
        final attendeeCount = eventData['attendee_count'] ?? 0;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.people_outline, color: Colors.white, size: 14),
              const SizedBox(width: 4),
              Text(
                attendeeCount.toString(),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
