import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:student_planner/models/planner_task.dart';
import 'package:student_planner/models/reminder_item.dart';
import 'package:student_planner/models/timetable_entry.dart';
import 'package:student_planner/services/database_service.dart';
import 'package:student_planner/services/reminder_service.dart';
import 'package:student_planner/services/timetable_sync_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseService db;

  setUp(() async {
    db = DatabaseService(customPath: inMemoryDatabasePath);
    await db.database;
  });

  tearDown(() async {
    await db.close();
  });

  test('DatabaseService seeds courses, tasks, timetable, and reminders once', () async {
    await db.seedInitialDataIfEmpty(clock: DateTime(2026, 11, 10, 8, 0));

    final courses = await db.getCourses();
    final tasks = await db.getTasks();
    final timetable = await db.getTimetableEntries();
    final reminders = await db.getReminders();

    expect(courses.length, 3);
    expect(tasks.length, 3);
    expect(timetable.length, 5);
    expect(reminders.length, 2);

    // Calling seed again should not duplicate rows.
    await db.seedInitialDataIfEmpty();
    expect((await db.getCourses()).length, 3);
  });

  test('TimetableSyncService parses .ics, deduplicates updates, and detects conflicts', () async {
    final syncService = TimetableSyncService(db);

    final firstResult = await syncService.syncFromIcsString(
      TimetableSyncService.sampleUniversityIcs(),
      clock: DateTime(2026, 11, 10, 9, 0),
    );
    expect(firstResult.importedCount, 3); // TU, TH for SE 320 + FR for DB 210
    expect(firstResult.updatedCount, 0);

    // Re-syncing the same UIDs should update existing entries instead of duplicating.
    final secondResult = await syncService.syncFromIcsString(
      TimetableSyncService.sampleUniversityIcs(),
      clock: DateTime(2026, 11, 10, 9, 5),
    );
    expect(secondResult.importedCount, 0);
    expect(secondResult.updatedCount, 3);

    // Adding an overlapping Tuesday session creates a conflict.
    await db.insertTimetableEntry(
      const TimetableEntry(
        title: 'Study Group',
        weekday: DateTime.tuesday,
        startMinutes: 14 * 60 + 30,
        endMinutes: 16 * 60,
      ),
    );
    final entries = await db.getTimetableEntries();
    final conflicts = TimetableSyncService.detectConflicts(entries);
    expect(conflicts.length, 1);

    // Exporting to .ics and re-parsing preserves class titles.
    final exported = syncService.exportToIcs(entries);
    final reparsed = syncService.parseIcs(exported);
    expect(reparsed.length, entries.length);
  });

  test('ReminderService bridges task reminders to native MethodChannel', () async {
    const channel = MethodChannel('com.planner.student_planner/reminders');
    final recordedCalls = <MethodCall>[];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      recordedCalls.add(call);
      return true;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final reminderService = ReminderService(db, channel: channel);
    final now = DateTime(2026, 11, 10, 10, 0);
    final savedTask = await db.insertTask(
      PlannerTask(
        title: 'Algorithms Quiz Prep',
        dueAt: now.add(const Duration(hours: 3)),
        priority: TaskPriority.high,
        reminderMinutesBefore: 30,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await reminderService.syncTaskReminder(savedTask);

    final reminders = await db.getReminders();
    expect(reminders.length, 1);
    expect(reminders.first.sourceType, ReminderSourceType.task);
    expect(
      recordedCalls.any((c) => c.method == 'scheduleReminder'),
      isTrue,
    );

    await reminderService.cancelRemindersForSource(
      ReminderSourceType.task,
      savedTask.id!,
    );
    expect(await db.getReminders(), isEmpty);
    expect(
      recordedCalls.any((c) => c.method == 'cancelReminder'),
      isTrue,
    );
  });
}

