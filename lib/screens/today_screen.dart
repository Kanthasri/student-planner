import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/timetable_entry.dart';
import '../state/planner_controller.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/task_card.dart';
import '../widgets/timetable_slot_card.dart';
import 'task_editor_sheet.dart';

/// Dashboard screen summarizing today's classes, urgent/due tasks, and reminders.
class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.controller,
    required this.onNavigateToTasks,
    required this.onNavigateToTimetable,
  });

  final PlannerController controller;
  final VoidCallback onNavigateToTasks;
  final VoidCallback onNavigateToTimetable;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final theme = Theme.of(context);
    final todayClasses = controller.timetableForWeekday(now.weekday);
    final overdue = controller.overdueTasks(clock: now);
    final dueToday = controller.tasksDueToday(clock: now);
    final activeReminders = controller.activeUpcomingReminders(clock: now);
    final priorityTasks = [...overdue, ...dueToday];

    return RefreshIndicator(
      onRefresh: controller.refreshAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Semantics(
            header: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEEE, MMMM d').format(now),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Academic Overview',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _SummaryMetricCard(
                  icon: Icons.event_note,
                  label: "Today's Classes",
                  value: '${todayClasses.length}',
                  onTap: onNavigateToTimetable,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryMetricCard(
                  icon: Icons.assignment_turned_in_outlined,
                  label: 'Due / Overdue',
                  value: '${priorityTasks.length}',
                  highlightWarning: overdue.isNotEmpty,
                  onTap: onNavigateToTasks,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryMetricCard(
                  icon: Icons.notifications_active_outlined,
                  label: 'Reminders',
                  value: '${activeReminders.length}',
                ),
              ),
            ],
          ),
          if (activeReminders.isNotEmpty) ...[
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text(
                'Upcoming Reminders',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            ...activeReminders.take(3).map((reminder) {
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
                child: ListTile(
                  leading: const Icon(Icons.alarm),
                  title: Text(
                    reminder.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${reminder.body} · ${DateFormat('EEE h:mm a').format(reminder.scheduledAt)}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Dismiss reminder',
                    onPressed: () => controller.dismissReminder(reminder),
                    icon: const Icon(Icons.check_circle_outline),
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    "${TimetableEntry.weekdayName(now.weekday)}'s Classes",
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: onNavigateToTimetable,
                child: const Text('Full Week'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (todayClasses.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No classes scheduled for today. Enjoy your study block!'),
              ),
            )
          else
            ...todayClasses.map(
              (entry) => TimetableSlotCard(
                entry: entry,
                onTap: onNavigateToTimetable,
              ),
            ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Focus Tasks',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: onNavigateToTasks,
                child: const Text('All Tasks'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (priorityTasks.isEmpty)
            EmptyStateView(
              icon: Icons.task_alt,
              title: 'All caught up for today',
              subtitle: 'You have no overdue or due-today tasks remaining.',
              actionLabel: 'Add a Task',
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
          else
            ...priorityTasks.map(
              (task) => TaskCard(
                task: task,
                course: controller.courseById(task.courseId),
                onToggleComplete: () => controller.toggleTaskCompletion(task),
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
                onDelete: () => controller.deleteTaskWithUndo(task),
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  const _SummaryMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    this.highlightWarning = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool highlightWarning;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = highlightWarning
        ? theme.colorScheme.errorContainer
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6);
    final fg = highlightWarning
        ? theme.colorScheme.onErrorContainer
        : theme.colorScheme.onSurface;

    return Semantics(
      button: onTap != null,
      label: '$label: $value',
      child: Card(
        color: bg,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            child: Column(
              children: [
                Icon(icon, color: fg),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

