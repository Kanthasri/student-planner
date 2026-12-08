import 'package:flutter/material.dart';

import '../models/timetable_entry.dart';

/// Accessible card displaying a scheduled timetable class session.
class TimetableSlotCard extends StatelessWidget {
  const TimetableSlotCard({
    super.key,
    required this.entry,
    this.hasConflict = false,
    this.onTap,
    this.onDelete,
  });

  final TimetableEntry entry;
  final bool hasConflict;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      label:
          '${entry.courseCode.isNotEmpty ? '${entry.courseCode} ' : ''}${entry.title}, '
          '${TimetableEntry.weekdayName(entry.weekday)} ${entry.formattedTimeRange}'
          '${entry.room.isNotEmpty ? ', room ${entry.room}' : ''}'
          '${hasConflict ? ', schedule conflict detected' : ''}',
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 8,
                  decoration: BoxDecoration(
                    color: hasConflict ? theme.colorScheme.error : entry.color,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(16),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (entry.courseCode.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: entry.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  entry.courseCode,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(
                                entry.title,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (onDelete != null)
                              IconButton(
                                tooltip: 'Remove ${entry.title}',
                                onPressed: onDelete,
                                icon: const Icon(Icons.delete_outline),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 14,
                          runSpacing: 4,
                          children: [
                            _InfoItem(
                              icon: Icons.access_time,
                              text: entry.formattedTimeRange,
                            ),
                            if (entry.room.isNotEmpty)
                              _InfoItem(
                                icon: Icons.location_on_outlined,
                                text: entry.room,
                              ),
                            if (entry.instructor.isNotEmpty)
                              _InfoItem(
                                icon: Icons.person_outline,
                                text: entry.instructor,
                              ),
                          ],
                        ),
                        if (hasConflict) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  size: 16,
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Time overlap with another class',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onErrorContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
        ),
      ],
    );
  }
}

