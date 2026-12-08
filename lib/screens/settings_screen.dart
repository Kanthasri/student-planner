import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/timetable_sync_service.dart';
import '../state/planner_controller.dart';

/// Accessibility, usability, cross-platform reminder, and timetable sync settings.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});

  final PlannerController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _syncUrlController;

  @override
  void initState() {
    super.initState();
    _syncUrlController = TextEditingController(
      text: widget.controller.settings.timetableSyncUrl,
    );
  }

  @override
  void dispose() {
    _syncUrlController.dispose();
    super.dispose();
  }

  Future<void> _syncRemoteUrl() async {
    final url = _syncUrlController.text.trim();
    await widget.controller.updateSettings(
      widget.controller.settings.copyWith(timetableSyncUrl: url),
    );
    try {
      final result = await widget.controller.syncFromUrl(url);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Semantics(
          header: true,
          child: Text(
            'Accessibility & Display',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Appearance',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                        ),
                      ],
                      selected: {settings.themeMode},
                      onSelectionChanged: (selection) {
                        widget.controller.updateSettings(
                          settings.copyWith(themeMode: selection.first),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('High Contrast Mode'),
                subtitle: const Text(
                  'Strengthens borders and foreground/background contrast ratios',
                ),
                value: settings.highContrast,
                onChanged: (value) {
                  widget.controller.updateSettings(
                    settings.copyWith(highContrast: value),
                  );
                },
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Reduce Motion'),
                subtitle: const Text(
                  'Disables page transition animations for vestibular comfort',
                ),
                value: settings.reduceMotion,
                onChanged: (value) {
                  widget.controller.updateSettings(
                    settings.copyWith(reduceMotion: value),
                  );
                },
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Readable Text Scale (${(settings.fontScale * 100).round()}%)',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<double>(
                      segments: const [
                        ButtonSegment(value: 1.0, label: Text('100%')),
                        ButtonSegment(value: 1.15, label: Text('115%')),
                        ButtonSegment(value: 1.3, label: Text('130%')),
                      ],
                      selected: {
                        if (settings.fontScale <= 1.05)
                          1.0
                        else if (settings.fontScale <= 1.22)
                          1.15
                        else
                          1.3,
                      },
                      onSelectionChanged: (selection) {
                        widget.controller.updateSettings(
                          settings.copyWith(fontScale: selection.first),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text(
            'Reminders & Cross-Platform Database',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: settings.defaultReminderMinutes,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Default Task Reminder Lead Time',
                  ),
                  items: const [
                    DropdownMenuItem(value: 15, child: Text('15 minutes before')),
                    DropdownMenuItem(value: 30, child: Text('30 minutes before')),
                    DropdownMenuItem(value: 60, child: Text('1 hour before')),
                    DropdownMenuItem(value: 120, child: Text('2 hours before')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      widget.controller.updateSettings(
                        settings.copyWith(defaultReminderMinutes: value),
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    await widget.controller.triggerQuickTestReminder();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Scheduled reminder in SQLite & native platform bridge.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.notifications_active),
                  label: const Text('Schedule Test Reminder'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text(
            'Timetable Sync (.ics Feed)',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _syncUrlController,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'University iCalendar (.ics) URL',
                    hintText: 'https://university.edu/calendar/my-schedule.ics',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.controller.isSyncing
                            ? null
                            : () async {
                                final result = await widget.controller.syncFromIcs(
                                  TimetableSyncService.sampleUniversityIcs(),
                                  providerName: 'Sample University Feed',
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(result.message)),
                                );
                              },
                        icon: const Icon(Icons.download_for_offline_outlined),
                        label: const Text('Sync Sample'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed:
                            widget.controller.isSyncing ? null : _syncRemoteUrl,
                        icon: const Icon(Icons.cloud_sync_outlined),
                        label: const Text('Sync URL'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (widget.controller.syncLogs.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Recent Sync Activity',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ...widget.controller.syncLogs.take(5).map((log) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  log.status == 'success'
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                ),
                title: Text(log.provider),
                subtitle: Text(log.message),
                trailing: Text(
                  DateFormat('MMM d, h:mm a').format(log.syncedAt),
                  style: theme.textTheme.labelSmall,
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

