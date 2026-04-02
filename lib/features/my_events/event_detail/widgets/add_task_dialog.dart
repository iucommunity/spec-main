import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/models/task_model.dart';
import 'package:spectraven/design/tokens.dart';

class AddTaskDialog extends StatefulWidget {
  final String eventId;
  const AddTaskDialog({required this.eventId, super.key});
  @override
  State<AddTaskDialog> createState() => AddTaskDialogState();
}

class AddTaskDialogState extends State<AddTaskDialog> {
  final TextEditingController _nameController = TextEditingController();
  @override
  Widget build(BuildContext context) {
    return Column(spacing: 16, children: [
      const Text(
        "Add Task",
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      const SizedBox(height: 12),
      MyInput(
        label: 'TASK NAME',
        placeholder: 'Task 1',
        controller: _nameController,
      ),
      const SizedBox(height: 20),
      Row(
        spacing: 16,
        children: [
          Expanded(
              child: ActionButton(
            onPressed: () async {
              if (_nameController.text.isEmpty) {
                AppHelper.showAlert(
                    context: context, content: 'Task name is required');
                return;
              }
              try {
                await FirebaseFirestore.instance
                    .collection('events')
                    .doc(widget.eventId)
                    .update({
                  'tasks': FieldValue.arrayUnion([
                    TaskModel(name: _nameController.text, isDone: false).toMap()
                  ])
                });
                if (context.mounted) context.pop(_nameController.text);
              } catch (e) {
                if (context.mounted) {
                  AppHelper.showAlert(
                      context: context, content: 'Failed to add task');
                }
                return;
              }
            },
            buttonText: "OK",
          )),
          Expanded(
              child: ActionButton(
            isActive: false,
            buttonText: "Cancel",
            onPressed: () => context.pop(),
          )),
        ],
      ),
    ]);
  }
}
