import 'package:flutter/services.dart';

import '../models/planner_task.dart';
import '../models/reminder_item.dart';
import '../models/timetable_entry.dart';
import 'database_service.dart';

/// Bridges SQLite reminder persistence with native Android (Java) and iOS
/// notification scheduling via [MethodChannel].
class ReminderService {
  ReminderService(
    this._database, {
    MethodChannel? channel,
  }) : _channel =
            channel ?? const MethodChannel('com.planner.student_planner/reminders');

  final DatabaseService _database;
  final MethodChannel _channel;

  Future<ReminderItem> scheduleReminder(ReminderItem reminder) async {
    final saved = reminder.id == null
        ? await _database.insertReminder(reminder)
        : reminder;

    if (reminder.id != null) {
      await _database.updateReminder(saved);
    }

    await _invokeNativeSchedule(saved);
    return saved;
  }

  Future<void> syncTaskReminder(PlannerTask task) async {
    if (task.id == null) return;
    await cancelRemindersForSource(ReminderSourceType.task, task.id!);

    if (task.isCompleted || task.reminderMinutesBefore == null) {
      return;
    }

    final reminderAt = task.reminderAt;
    if (reminderAt == null) return;

    await scheduleReminder(
      ReminderItem(
        title: 'Task Due: ${task.title}',
        body: 'Due at ${_formatDateTime(task.dueAt)} (${task.priority.label} priority)',
        scheduledAt: reminderAt,
        sourceType: ReminderSourceType.task,
        sourceId: task.id,
      ),
    );
  }

  Future<void> syncTimetableReminder(
    TimetableEntry entry, {
    DateTime? clock,
  }) async {
    if (entry.id == null) return;
    await cancelRemindersForSource(ReminderSourceType.timetable, entry.id!);

    final minutesBefore = entry.reminderMinutesBefore;
    if (minutesBefore == null) return;

    final now = clock ?? DateTime.now();
    final nextClass = entry.nextOccurrence(now);
    final triggerAt = nextClass.subtract(Duration(minutes: minutesBefore));
    final location = entry.room.isNotEmpty ? ' in ${entry.room}' : '';

    await scheduleReminder(
      ReminderItem(
        title: 'Class Soon: ${entry.courseCode.isNotEmpty ? '${entry.courseCode} · ' : ''}${entry.title}',
        body: 'Starts at ${TimetableEntry.formatMinutes(entry.startMinutes)}$location',
        scheduledAt: triggerAt,
        sourceType: ReminderSourceType.timetable,
        sourceId: entry.id,
      ),
    );
  }

  Future<void> cancelRemindersForSource(
    ReminderSourceType sourceType,
    int sourceId,
  ) async {
    final existing = await _database.getReminders(includeDismissed: true);
    for (final item in existing) {
      if (item.sourceType == sourceType &&
          item.sourceId == sourceId &&
          item.id != null) {
        await _invokeNativeCancel(item.id!);
      }
    }
    await _database.deleteRemindersForSource(sourceType, sourceId);
  }

  Future<void> dismissReminder(ReminderItem reminder) async {
    if (reminder.id == null) return;
    await _invokeNativeCancel(reminder.id!);
    await _database.updateReminder(
      reminder.copyWith(isDismissed: true, isTriggered: true),
    );
  }

  Future<bool> hasNativeNotificationPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'hasNotificationPermission',
      );
      return result ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<void> _invokeNativeSchedule(ReminderItem reminder) async {
    if (reminder.id == null) return;
    try {
      await _channel.invokeMethod<bool>('scheduleReminder', {
        'id': reminder.id,
        'title': reminder.title,
        'body': reminder.body,
        'triggerAtMillis': reminder.scheduledAt.millisecondsSinceEpoch,
      });
    } on MissingPluginException {
      // Desktop / widget-test fallback: reminder remains stored in SQLite.
    } on PlatformException {
      // Fail gracefully so database state remains consistent.
    }
  }

  Future<void> _invokeNativeCancel(int id) async {
    try {
      await _channel.invokeMethod<bool>('cancelReminder', {'id': id});
    } on MissingPluginException {
      // Desktop / test fallback.
    } on PlatformException {
      // Fail gracefully.
    }
  }

  static String _formatDateTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '${dt.month}/${dt.day} $hour:$min $period';
  }
}

