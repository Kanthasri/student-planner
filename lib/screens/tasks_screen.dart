import 'package:flutter/material.dart';

import '../models/planner_task.dart';
import '../state/planner_controller.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/task_card.dart';
import 'task_editor_sheet.dart';

/// Full task management view with search, status/priority filtering, and undo delete.
class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key, required this.controller});

  final PlannerController controller;

  Future<void> _deleteWithUndo(BuildContext context, PlannerTask task) async {
    final removed = await controller.deleteTaskWithUndo(task);
    if (removed == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${removed.title}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => controller.restoreTask(removed),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = controller.filteredTasks();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            onChanged: controller.setSearchQuery,
            decoration: const InputDecoration(
              hintText: 'Search tasks, notes, or course codes...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              ...TaskFilter.values.map((filter) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter.label),
                    selected: controller.taskFilter == filter,
                    onSelected: (_) => controller.setTaskFilter(filter),
                  ),
                );
              }),
              const SizedBox(width: 8),
              ...TaskPriority.values.map((priority) {
                final selected = controller.priorityFilter == priority;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(priority.label),
                    selected: selected,
                    onSelected: (value) =>
                        controller.setPriorityFilter(value ? priority : null),
                  ),
                );
              }),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? EmptyStateView(
                  icon: Icons.checklist_rtl,
                  title: 'No matching tasks',
                  subtitle:
                      'Adjust your filters or add a new assignment or study task.',
                  actionLabel: 'New Task',
                  onAction: () async {
                    final created = await TaskEditorSheet.show(
                      context,
                      courses: controller.courses,
                      defaultReminderMinutes:
                          controller.settings.defaultReminderMinutes,
                    );
                    if (created != null) {
                      await controller.saveTask(created);
                    }
                  },
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final task = filtered[index];
                    return TaskCard(
                      task: task,
                      course: controller.courseById(task.courseId),
                      onToggleComplete: () =>
                          controller.toggleTaskCompletion(task),
                      onEdit: () async {
                        final updated = await TaskEditorSheet.show(
                          context,
                          existingTask: task,
                          courses: controller.courses,
                          defaultReminderMinutes:
                              controller.settings.defaultReminderMinutes,
                        );
                        if (updated != null) {
                          await controller.saveTask(updated);
                        }
                      },
                      onDelete: () => _deleteWithUndo(context, task),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

