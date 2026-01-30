import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/models/task_model.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/add_task_dialog.dart';

class EventTasksWidget extends StatefulWidget {
  final EventModel event;
  final bool isEditable;

  const EventTasksWidget({
    required this.event,
    required this.isEditable,
    super.key,
  });

  @override
  State<EventTasksWidget> createState() => _EventTasksWidgetState();
}

class _EventTasksWidgetState extends State<EventTasksWidget> {
  bool showTasks = true;

  @override
  Widget build(BuildContext context) {
    // Sort tasks: undone first, done last
    final sortedTasks = [...widget.event.tasks]
      ..sort((a, b) => (a.isDone ? 1 : 0).compareTo(b.isDone ? 1 : 0));

    return Card.outlined(
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTasksHeader(),
            if (showTasks && sortedTasks.isNotEmpty)
              Column(
                children: sortedTasks
                    .map((task) => _buildSimpleTaskItem(task))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTasksHeader() {
    return Row(
      children: [
        Text("Tasks", style: TextStyles.h5),
        const Spacer(),
        if (widget.isEditable)
          IconButton(
            icon: const Icon(Icons.add),
            iconSize: 24,
            visualDensity: VisualDensity.compact,
            onPressed: () {
              AppHelper.showPopup(
                context,
                AddTaskDialog(eventId: widget.event.id),
              );
            },
          ),
        IconButton(
          icon: Icon(
            showTasks ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
          ),
          iconSize: 24,
          visualDensity: VisualDensity.compact,
          onPressed: () => setState(() => showTasks = !showTasks),
        ),
      ],
    );
  }

  Widget _buildSimpleTaskItem(TaskModel task) {
    return Row(
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: Icon(
            task.isDone ? Icons.check_box : Icons.check_box_outline_blank,
            color: task.isDone ? Colors.green : Colors.grey,
          ),
          onPressed: () async {
            try {
              // Toggle locally
              setState(() {
                task.isDone = !task.isDone;
              });

              // Push update to Firestore
              await FirebaseFirestore.instance
                  .collection('events')
                  .doc(widget.event.id)
                  .update({
                'tasks': widget.event.tasks.map((t) => t.toMap()).toList(),
              });
            } catch (e) {
              // Revert if Firestore fails
              setState(() {
                task.isDone = !task.isDone;
              });
              AppHelper.showAlert(
                context: context,
                content: 'Failed to update task status',
              );
            }
          },
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            task.name,
            overflow: TextOverflow.ellipsis,
            style: TextStyles.text.copyWith(
              decoration: task.isDone
                  ? TextDecoration.lineThrough
                  : TextDecoration.none,
              color: task.isDone ? ColorConstants.neutral3 : null,
            ),
          ),
        ),
        IconButton(
            onPressed: () async {
              setState(() {
                widget.event.tasks.remove(task);
              });
              try {
                await FirebaseFirestore.instance
                    .collection('events')
                    .doc(widget.event.id)
                    .update({
                  'tasks': widget.event.tasks.map((t) => t.toMap()).toList(),
                });
              } catch (e) {
                AppHelper.showAlert(
                  context: context,
                  content: 'Failed to delete task',
                );
              }
            },
            icon: Icon(IconlyLight.delete))
      ],
    );
  }
}
