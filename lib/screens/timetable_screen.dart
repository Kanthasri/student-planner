import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/timetable_entry.dart';
import '../services/timetable_sync_service.dart';
import '../state/planner_controller.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/timetable_slot_card.dart';
import 'timetable_editor_sheet.dart';

/// Weekly and daily academic timetable screen with conflict detection and .ics sync.
class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key, required this.controller});

  final PlannerController controller;

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  int _selectedWeekday = DateTime.now().weekday;
  bool _showFullWeek = false;

  Future<void> _showSyncDialog() async {
    final icsController = TextEditingController(
      text: TimetableSyncService.sampleUniversityIcs(),
    );
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sync Timetable (.ics)'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Paste an iCalendar (.ics) feed below or sync the sample university timetable to import and deduplicate weekly classes.',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: icsController,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'iCalendar (.ics) Payload',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final exported = widget.controller.exportTimetableAsIcs();
                await Clipboard.setData(ClipboardData(text: exported));
                if (!mounted || !dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Timetable exported as .ics to clipboard.'),
                  ),
                );
              },
              icon: const Icon(Icons.copy),
              label: const Text('Export .ics'),
            ),
            FilledButton.icon(
              onPressed: () async {
                final result = await widget.controller.syncFromIcs(
                  icsController.text,
                );
                if (!mounted || !dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(result.message)),
                );
              },
              icon: const Icon(Icons.sync),
              label: const Text('Sync Now'),
            ),
          ],
        );
      },
    );
    icsController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final conflicts = widget.controller.timetableConflicts;
    final conflictingIds = <int>{
      for (final pair in conflicts) ...[
        if (pair.$1.id != null) pair.$1.id!,
        if (pair.$2.id != null) pair.$2.id!,
      ],
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment<bool>(
                      value: false,
                      icon: Icon(Icons.view_day_outlined),
                      label: Text('Day'),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      icon: Icon(Icons.calendar_view_week),
                      label: Text('Week'),
                    ),
                  ],
                  selected: {_showFullWeek},
                  onSelectionChanged: (selection) {
                    setState(() => _showFullWeek = selection.first);
                  },
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: widget.controller.isSyncing ? null : _showSyncDialog,
                icon: widget.controller.isSyncing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync),
                label: const Text('Sync'),
              ),
            ],
          ),
        ),
        if (conflicts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Material(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${conflicts.length} schedule conflict(s) detected in your timetable.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (!_showFullWeek)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: List.generate(7, (index) {
                final day = index + 1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(TimetableEntry.weekdayName(day, short: true)),
                    selected: _selectedWeekday == day,
                    onSelected: (_) => setState(() => _selectedWeekday = day),
                  ),
                );
              }),
            ),
          ),
        Expanded(
          child: _showFullWeek
              ? _buildFullWeekList(conflictingIds)
              : _buildSingleDayList(conflictingIds),
        ),
      ],
    );
  }

  Widget _buildSingleDayList(Set<int> conflictingIds) {
    final entries = widget.controller.timetableForWeekday(_selectedWeekday);
    if (entries.isEmpty) {
      return EmptyStateView(
        icon: Icons.event_available,
        title: 'No classes on ${TimetableEntry.weekdayName(_selectedWeekday)}',
        subtitle:
            'Add a lecture or sync your university iCalendar (.ics) schedule.',
        actionLabel: 'Add Class',
        onAction: () async {
          final created = await TimetableEditorSheet.show(
            context,
            initialWeekday: _selectedWeekday,
            courses: widget.controller.courses,
          );
          if (created != null) {
            await widget.controller.saveTimetableEntry(created);
          }
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return TimetableSlotCard(
          entry: entry,
          hasConflict: entry.id != null && conflictingIds.contains(entry.id),
          onTap: () async {
            final updated = await TimetableEditorSheet.show(
              context,
              existingEntry: entry,
              initialWeekday: entry.weekday,
              courses: widget.controller.courses,
            );
            if (updated != null) {
              await widget.controller.saveTimetableEntry(updated);
            }
          },
          onDelete: () => widget.controller.deleteTimetableEntry(entry),
        );
      },
    );
  }

  Widget _buildFullWeekList(Set<int> conflictingIds) {
    final all = widget.controller.timetable;
    if (all.isEmpty) {
      return EmptyStateView(
        icon: Icons.calendar_month,
        title: 'Timetable is empty',
        subtitle: 'Tap Sync to import an .ics timetable or add a class manually.',
        actionLabel: 'Sync Sample Timetable',
        onAction: () => widget.controller.syncFromIcs(
          TimetableSyncService.sampleUniversityIcs(),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: 7,
      itemBuilder: (context, index) {
        final day = index + 1;
        final dayEntries = widget.controller.timetableForWeekday(day);
        if (dayEntries.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Semantics(
                header: true,
                child: Text(
                  TimetableEntry.weekdayName(day),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            ...dayEntries.map(
              (entry) => TimetableSlotCard(
                entry: entry,
                hasConflict:
                    entry.id != null && conflictingIds.contains(entry.id),
                onTap: () async {
                  final updated = await TimetableEditorSheet.show(
                    context,
                    existingEntry: entry,
                    initialWeekday: entry.weekday,
                    courses: widget.controller.courses,
                  );
                  if (updated != null) {
                    await widget.controller.saveTimetableEntry(updated);
                  }
                },
                onDelete: () => widget.controller.deleteTimetableEntry(entry),
              ),
            ),
          ],
        );
      },
    );
  }
}

