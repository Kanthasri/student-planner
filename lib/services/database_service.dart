import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/course.dart';
import '../models/planner_task.dart';
import '../models/reminder_item.dart';
import '../models/sync_log.dart';
import '../models/timetable_entry.dart';

/// Cross-platform SQLite persistence layer supporting Android, iOS, desktop, and tests.
class DatabaseService {
  DatabaseService({String? customPath}) : _customPath = customPath;

  static const String _databaseName = 'student_planner.db';
  static const int _databaseVersion = 1;

  final String? _customPath;
  Database? _database;
  static bool _ffiInitialized = false;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _openDatabase();
    return _database!;
  }

  static void _ensurePlatformFactory() {
    if (kIsWeb) return;
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      if (!_ffiInitialized) {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
        _ffiInitialized = true;
      }
    }
  }

  Future<Database> _openDatabase() async {
    _ensurePlatformFactory();
    final dbPath = _customPath ?? p.join(await getDatabasesPath(), _databaseName);
    return openDatabase(
      dbPath,
      version: _databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE courses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        instructor TEXT NOT NULL DEFAULT '',
        color_value INTEGER NOT NULL,
        credit_hours INTEGER NOT NULL DEFAULT 3
      )
    ''');

    await db.execute('''
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        course_id INTEGER REFERENCES courses(id) ON DELETE SET NULL,
        due_at TEXT NOT NULL,
        priority TEXT NOT NULL DEFAULT 'medium',
        status TEXT NOT NULL DEFAULT 'todo',
        reminder_minutes_before INTEGER,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE timetable_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER REFERENCES courses(id) ON DELETE SET NULL,
        title TEXT NOT NULL,
        course_code TEXT NOT NULL DEFAULT '',
        room TEXT NOT NULL DEFAULT '',
        instructor TEXT NOT NULL DEFAULT '',
        weekday INTEGER NOT NULL,
        start_minutes INTEGER NOT NULL,
        end_minutes INTEGER NOT NULL,
        color_value INTEGER NOT NULL,
        is_recurring INTEGER NOT NULL DEFAULT 1,
        sync_uid TEXT UNIQUE,
        reminder_minutes_before INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        scheduled_at TEXT NOT NULL,
        source_type TEXT NOT NULL,
        source_id INTEGER,
        is_triggered INTEGER NOT NULL DEFAULT 0,
        is_dismissed INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        provider TEXT NOT NULL,
        status TEXT NOT NULL,
        entries_imported INTEGER NOT NULL DEFAULT 0,
        entries_updated INTEGER NOT NULL DEFAULT 0,
        message TEXT NOT NULL DEFAULT '',
        synced_at TEXT NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_tasks_due_at ON tasks(due_at)');
    await db.execute(
      'CREATE INDEX idx_timetable_weekday ON timetable_entries(weekday, start_minutes)',
    );
    await db.execute(
      'CREATE INDEX idx_reminders_scheduled ON reminders(scheduled_at, is_dismissed)',
    );
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }

  // ---- Courses ----

  Future<List<Course>> getCourses() async {
    final db = await database;
    final rows = await db.query('courses', orderBy: 'code ASC');
    return rows.map(Course.fromMap).toList();
  }

  Future<Course> insertCourse(Course course) async {
    final db = await database;
    final id = await db.insert('courses', course.toMap());
    return course.copyWith(id: id);
  }

  Future<int> updateCourse(Course course) async {
    final db = await database;
    return db.update(
      'courses',
      course.toMap(),
      where: 'id = ?',
      whereArgs: [course.id],
    );
  }

  Future<int> deleteCourse(int id) async {
    final db = await database;
    return db.delete('courses', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Tasks ----

  Future<List<PlannerTask>> getTasks() async {
    final db = await database;
    final rows = await db.query('tasks', orderBy: 'due_at ASC');
    return rows.map(PlannerTask.fromMap).toList();
  }

  Future<PlannerTask> insertTask(PlannerTask task) async {
    final db = await database;
    final id = await db.insert('tasks', task.toMap());
    return task.copyWith(id: id);
  }

  Future<int> updateTask(PlannerTask task) async {
    final db = await database;
    return db.update(
      'tasks',
      task.toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<int> deleteTask(int id) async {
    final db = await database;
    return db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Timetable Entries ----

  Future<List<TimetableEntry>> getTimetableEntries() async {
    final db = await database;
    final rows = await db.query(
      'timetable_entries',
      orderBy: 'weekday ASC, start_minutes ASC',
    );
    return rows.map(TimetableEntry.fromMap).toList();
  }

  Future<TimetableEntry> insertTimetableEntry(TimetableEntry entry) async {
    final db = await database;
    final id = await db.insert('timetable_entries', entry.toMap());
    return entry.copyWith(id: id);
  }

  Future<int> updateTimetableEntry(TimetableEntry entry) async {
    final db = await database;
    return db.update(
      'timetable_entries',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<int> deleteTimetableEntry(int id) async {
    final db = await database;
    return db.delete('timetable_entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<TimetableEntry?> findTimetableEntryBySyncUid(String syncUid) async {
    final db = await database;
    final rows = await db.query(
      'timetable_entries',
      where: 'sync_uid = ?',
      whereArgs: [syncUid],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return TimetableEntry.fromMap(rows.first);
  }

  // ---- Reminders ----

  Future<List<ReminderItem>> getReminders({bool includeDismissed = false}) async {
    final db = await database;
    final rows = await db.query(
      'reminders',
      where: includeDismissed ? null : 'is_dismissed = 0',
      orderBy: 'scheduled_at ASC',
    );
    return rows.map(ReminderItem.fromMap).toList();
  }

  Future<ReminderItem> insertReminder(ReminderItem reminder) async {
    final db = await database;
    final id = await db.insert('reminders', reminder.toMap());
    return reminder.copyWith(id: id);
  }

  Future<int> updateReminder(ReminderItem reminder) async {
    final db = await database;
    return db.update(
      'reminders',
      reminder.toMap(),
      where: 'id = ?',
      whereArgs: [reminder.id],
    );
  }

  Future<int> deleteRemindersForSource(
    ReminderSourceType sourceType,
    int sourceId,
  ) async {
    final db = await database;
    return db.delete(
      'reminders',
      where: 'source_type = ? AND source_id = ?',
      whereArgs: [sourceType.name, sourceId],
    );
  }

  // ---- Sync Logs ----

  Future<List<SyncLog>> getSyncLogs({int limit = 20}) async {
    final db = await database;
    final rows = await db.query(
      'sync_logs',
      orderBy: 'synced_at DESC',
      limit: limit,
    );
    return rows.map(SyncLog.fromMap).toList();
  }

  Future<SyncLog> insertSyncLog(SyncLog log) async {
    final db = await database;
    final id = await db.insert('sync_logs', log.toMap());
    return SyncLog(
      id: id,
      provider: log.provider,
      status: log.status,
      entriesImported: log.entriesImported,
      entriesUpdated: log.entriesUpdated,
      message: log.message,
      syncedAt: log.syncedAt,
    );
  }

  /// Seeds starter academic courses, tasks, and weekly timetable entries once.
  Future<void> seedInitialDataIfEmpty({DateTime? clock}) async {
    final existingCourses = await getCourses();
    final existingTasks = await getTasks();
    final existingTimetable = await getTimetableEntries();
    if (existingCourses.isNotEmpty ||
        existingTasks.isNotEmpty ||
        existingTimetable.isNotEmpty) {
      return;
    }

    final now = clock ?? DateTime.now();
    final csCourse = await insertCourse(
      const Course(
        code: 'CS 301',
        name: 'Data Structures & Algorithms',
        instructor: 'Dr. Elena Rostova',
        colorValue: 0xFF2563EB,
        creditHours: 4,
      ),
    );
    final mathCourse = await insertCourse(
      const Course(
        code: 'MATH 240',
        name: 'Linear Algebra',
        instructor: 'Prof. Marcus Chen',
        colorValue: 0xFF0D9488,
        creditHours: 3,
      ),
    );
    final hciCourse = await insertCourse(
      const Course(
        code: 'HCI 310',
        name: 'Accessible UI & UX Design',
        instructor: 'Dr. Priya Nair',
        colorValue: 0xFF7C3AED,
        creditHours: 3,
      ),
    );

    final todayEvening = DateTime(now.year, now.month, now.day, 18, 0);
    final tomorrowAfternoon = todayEvening.add(const Duration(days: 1));
    final inThreeDays = todayEvening.add(const Duration(days: 3));

    final task1 = await insertTask(
      PlannerTask(
        title: 'Submit Graph Traversal Lab 4',
        description: 'Implement BFS/DFS shortest-path benchmark and unit tests.',
        courseId: csCourse.id,
        dueAt: todayEvening.isBefore(now)
            ? now.add(const Duration(hours: 3))
            : todayEvening,
        priority: TaskPriority.high,
        status: TaskStatus.inProgress,
        reminderMinutesBefore: 60,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final task2 = await insertTask(
      PlannerTask(
        title: 'Complete Eigenvalues Problem Set',
        description: 'Questions 1 through 8 in Chapter 5.',
        courseId: mathCourse.id,
        dueAt: tomorrowAfternoon,
        priority: TaskPriority.medium,
        status: TaskStatus.todo,
        reminderMinutesBefore: 120,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await insertTask(
      PlannerTask(
        title: 'WCAG Contrast Audit for Prototype',
        description: 'Verify 4.5:1 contrast and TalkBack/VoiceOver focus order.',
        courseId: hciCourse.id,
        dueAt: inThreeDays,
        priority: TaskPriority.urgent,
        status: TaskStatus.todo,
        reminderMinutesBefore: 30,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await insertTimetableEntry(
      TimetableEntry(
        courseId: csCourse.id,
        title: 'Algorithms Lecture',
        courseCode: 'CS 301',
        room: 'Engineering Hall 204',
        instructor: 'Dr. Elena Rostova',
        weekday: DateTime.monday,
        startMinutes: 9 * 60,
        endMinutes: 10 * 60 + 30,
        colorValue: csCourse.colorValue,
        syncUid: 'seed-cs301-mon',
        reminderMinutesBefore: 15,
      ),
    );
    await insertTimetableEntry(
      TimetableEntry(
        courseId: mathCourse.id,
        title: 'Linear Algebra Seminar',
        courseCode: 'MATH 240',
        room: 'Science Center 112',
        instructor: 'Prof. Marcus Chen',
        weekday: DateTime.tuesday,
        startMinutes: 11 * 60,
        endMinutes: 12 * 60 + 15,
        colorValue: mathCourse.colorValue,
        syncUid: 'seed-math240-tue',
        reminderMinutesBefore: 15,
      ),
    );
    await insertTimetableEntry(
      TimetableEntry(
        courseId: hciCourse.id,
        title: 'Accessible UI Studio',
        courseCode: 'HCI 310',
        room: 'Design Lab 3B',
        instructor: 'Dr. Priya Nair',
        weekday: DateTime.wednesday,
        startMinutes: 14 * 60,
        endMinutes: 15 * 60 + 30,
        colorValue: hciCourse.colorValue,
        syncUid: 'seed-hci310-wed',
        reminderMinutesBefore: 15,
      ),
    );
    await insertTimetableEntry(
      TimetableEntry(
        courseId: csCourse.id,
        title: 'Algorithms Lab',
        courseCode: 'CS 301',
        room: 'Computing Lab 101',
        instructor: 'Dr. Elena Rostova',
        weekday: DateTime.thursday,
        startMinutes: 10 * 60,
        endMinutes: 11 * 60 + 30,
        colorValue: csCourse.colorValue,
        syncUid: 'seed-cs301-thu',
        reminderMinutesBefore: 15,
      ),
    );
    await insertTimetableEntry(
      TimetableEntry(
        courseId: mathCourse.id,
        title: 'Linear Algebra Recitation',
        courseCode: 'MATH 240',
        room: 'Science Center 112',
        instructor: 'Prof. Marcus Chen',
        weekday: DateTime.friday,
        startMinutes: 13 * 60,
        endMinutes: 14 * 60,
        colorValue: mathCourse.colorValue,
        syncUid: 'seed-math240-fri',
        reminderMinutesBefore: 15,
      ),
    );

    if (task1.reminderAt != null) {
      await insertReminder(
        ReminderItem(
          title: 'Task Due Soon: ${task1.title}',
          body: 'CS 301 assignment reminder',
          scheduledAt: task1.reminderAt!,
          sourceType: ReminderSourceType.task,
          sourceId: task1.id,
        ),
      );
    }
    if (task2.reminderAt != null) {
      await insertReminder(
        ReminderItem(
          title: 'Upcoming Assignment: ${task2.title}',
          body: 'MATH 240 problem set reminder',
          scheduledAt: task2.reminderAt!,
          sourceType: ReminderSourceType.task,
          sourceId: task2.id,
        ),
      );
    }
  }
}
