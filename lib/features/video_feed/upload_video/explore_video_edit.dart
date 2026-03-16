import 'package:spectraven/common/widgets/story_editor/flutter_story_editor.dart';
import 'package:spectraven/common/widgets/story_editor/src/controller/controller.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ExploreVideoEdit extends StatefulWidget {
  final XFile file;
  final String? eventId;
  final String? eventName;
  const ExploreVideoEdit({
    required this.file,
    this.eventId,
    this.eventName,
    super.key,
  });

  @override
  _ExploreVideoEditState createState() => _ExploreVideoEditState();
}

class _ExploreVideoEditState extends State<ExploreVideoEdit> {
  FlutterStoryEditorController controller = FlutterStoryEditorController();
  final _exportingProgress = ValueNotifier<double>(0.0);
  final _isExporting = ValueNotifier<bool>(false);
  final double height = 60;
  double speed = 1.0;
  @override
  void dispose() async {
    _exportingProgress.dispose();
    _isExporting.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FlutterStoryEditor(
      controller: controller,
      video: widget.file,
      eventId: widget.eventId,
      eventName: widget.eventName,
    );
  }
}
