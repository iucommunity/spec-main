import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class WatchVideoDialog extends StatefulWidget {
  const WatchVideoDialog({super.key, required this.url});
  final String url;

  @override
  _WatchVideoDialogState createState() => _WatchVideoDialogState();
}

class _WatchVideoDialogState extends State<WatchVideoDialog> {
  late VideoPlayerController videoPlayerController;
  late ChewieController chewieController;
  @override
  void initState() {
    super.initState();
    videoPlayerController =
        VideoPlayerController.networkUrl(Uri.parse(widget.url));
    chewieController = ChewieController(
        fullScreenByDefault: true,
        allowFullScreen: false,
        videoPlayerController: videoPlayerController,
        showOptions: false,
        autoPlay: true,
        looping: false);
  }

  @override
  void dispose() {
    videoPlayerController.dispose();
    chewieController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
        canPop: false,
        onPopInvoked: (didPop) {
          if (didPop) return;
          Navigator.pop(context);
        },
        child: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                color: Colors.white,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
              backgroundColor: Color(0xff161616),
            ),
            body: Chewie(controller: chewieController)));
  }
}
