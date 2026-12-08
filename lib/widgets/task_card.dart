import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/course.dart';
import '../models/planner_task.dart';

/// Accessible card displaying a task with completion toggle, priority badge,
/// course label, due date, and reminder indicator.
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    this.course,
    required this.onToggleComplete,
    required this.onEdit,
    required this.onDelete,
  });

  final PlannerTask task;
  final Course? course;
  final VoidCallback onToggleComplete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final isOverdue = task.isOverdue(now);
    final dueFormatted = DateFormat('EEE, MMM d · h:mm a').format(task.dueAt);

    final (priorityBg, priorityFg, priorityIcon) = switch (task.priority) {
      TaskPriority.urgent => (
        theme.colorScheme.errorContainer,
        theme.colorScheme.onErrorContainer,
        Icons.priority_high,
      ),
      TaskPriority.high => (
        const Color(0xFFFEF3C7),
        const Color(0xFF78350F),
        Icons.flag,
      ),
      TaskPriority.medium => (
        theme.colorScheme.secondaryContainer,
        theme.colorScheme.onSecondaryContainer,
        Icons.outlined_flag,
      ),
      TaskPriority.low => (
        theme.colorScheme.surfaceContainerHighest,
        theme.colorScheme.onSurfaceVariant,
        Icons.low_priority,
      ),
    };

    return Semantics(
      container: true,
      label:
          '${task.title}, ${task.isCompleted ? 'completed' : 'active'}, '
          'priority ${task.priority.label}, due $dueFormatted'
          '${course != null ? ', course ${course!.code}' : ''}',
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onEdit,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  label: task.isCompleted
                      ? 'Mark ${task.title} as not completed'
                      : 'Mark ${task.title} as completed',
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Checkbox(
                      value: task.isCompleted,
                      onChanged: (_) => onToggleComplete(),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.isCompleted
                              ? theme.colorScheme.onSurfaceVariant
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                      if (task.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          task.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (course != null)
                            _MetaBadge(
                              icon: Icons.book_outlined,
                              label: course!.code,
                              backgroundColor: course!.color.withValues(alpha: 0.14),
                              foregroundColor: theme.colorScheme.onSurface,
                              borderColor: course!.color,
                            ),
                          _MetaBadge(
                            icon: priorityIcon,
                            label: task.priority.label,
                            backgroundColor: priorityBg,
                            foregroundColor: priorityFg,
                          ),
                          _MetaBadge(
                            icon: isOverdue
                                ? Icons.warning_amber_rounded
                                : Icons.schedule,
                            label: isOverdue ? 'Overdue · $dueFormatted' : dueFormatted,
                            backgroundColor: isOverdue
                                ? theme.colorScheme.errorContainer
                                : theme.colorScheme.surfaceContainerHighest,
                            foregroundColor: isOverdue
                                ? theme.colorScheme.onErrorContainer
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          if (task.reminderMinutesBefore != null)
                            _MetaBadge(
                              icon: Icons.notifications_active_outlined,
                              label: '${task.reminderMinutesBefore}m before',
                              backgroundColor: theme.colorScheme.primaryContainer,
                              foregroundColor: theme.colorScheme.onPrimaryContainer,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Delete ${task.title}',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.borderColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foregroundColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

