import 'dart:io';
import 'package:spectraven/common/widgets/story_editor/src/const/filters.dart';
import 'package:spectraven/common/widgets/story_editor/src/enums/story_editing_modes.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// A controller class for managing state in a Flutter story editing application.
///
/// This class uses `ChangeNotifier` to provide updates to listeners about changes in the editing state,
/// selected files, applied filters, and stroke data for the story being edited.
class FlutterStoryEditorController extends ChangeNotifier {
  // Notifier for the current editing mode.
  final editingModeNotifier =
      ValueNotifier<StoryEditingModes>(StoryEditingModes.none);

  /// Gets the currently selected editing mode.
  StoryEditingModes get editingModeSelected => editingModeNotifier.value;

  /// Sets the editing mode and notifies listeners.
  set setStoryEditingModeSelected(
      StoryEditingModes newStoryEditingSelectedMode) {
    editingModeNotifier.value = newStoryEditingSelectedMode;
    notifyListeners();
  }

  // Notifier for the currently selected file.
  final fileNotifier = ValueNotifier<XFile?>(null);

  /// Gets the currently selected file.
  XFile? get fileSelected => fileNotifier.value;

  /// Sets the selected file and notifies listeners.
  set setFileSelected(XFile? newFile) {
    fileNotifier.value = newFile;
    notifyListeners();
  }

  // Notifier for the currently applied filter.
  final filterNotifier = ValueNotifier<List<double>>(noFiler);

  /// Gets the currently applied filter.
  List<double>? get filterSelected => filterNotifier.value;

  /// Sets the applied filter and notifies listeners.
  set setFilterSelected(List<double> newFilter) {
    filterNotifier.value = newFilter;
    notifyListeners();
  }
}
