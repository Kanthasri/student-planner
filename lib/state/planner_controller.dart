import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../models/course.dart';
import '../models/planner_task.dart';
import '../models/reminder_item.dart';
import '../models/sync_log.dart';
import '../models/timetable_entry.dart';
import '../services/database_service.dart';
import '../services/reminder_service.dart';
import '../services/settings_service.dart';
import '../services/timetable_sync_service.dart';

/// Filter tabs supported on the Tasks screen.
enum TaskFilter {
  all('All'),
  today('Today'),
  upcoming('Upcoming'),
  completed('Completed');

  const TaskFilter(this.label);
  final String label;
}

/// Central reactive application state coordinating SQLite persistence,
/// task management, reminders, timetable sync, and accessibility preferences.
class PlannerController extends ChangeNotifier {
  PlannerController({
    required DatabaseService databaseService,
    required ReminderService reminderService,
    required TimetableSyncService timetableSyncService,
    required SettingsService settingsService,
  })  : _database = databaseService,
        _reminderService = reminderService,
        _syncService = timetableSyncService,
        _settingsService = settingsService;

  final DatabaseService _database;
  final ReminderService _reminderService;
  final TimetableSyncService _syncService;
  final SettingsService _settingsService;

  List<Course> _courses = [];
  List<PlannerTask> _tasks = [];
  List<TimetableEntry> _timetable = [];
  List<ReminderItem> _reminders = [];
  List<SyncLog> _syncLogs = [];
  AppSettings _settings = const AppSettings();

  bool _isLoading = true;
  bool _isSyncing = false;
  String? _errorMessage;
  TaskFilter _taskFilter = TaskFilter.all;
  TaskPriority? _priorityFilter;
  String _searchQuery = '';

  List<Course> get courses => List.unmodifiable(_courses);
  List<PlannerTask> get tasks => List.unmodifiable(_tasks);
  List<TimetableEntry> get timetable => List.unmodifiable(_timetable);
  List<ReminderItem> get reminders => List.unmodifiable(_reminders);
  List<SyncLog> get syncLogs => List.unmodifiable(_syncLogs);
  AppSettings get settings => _settings;

  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get errorMessage => _errorMessage;
  TaskFilter get taskFilter => _taskFilter;
  TaskPriority? get priorityFilter => _priorityFilter;
  String get searchQuery => _searchQuery;

  List<(TimetableEntry, TimetableEntry)> get timetableConflicts =>
      TimetableSyncService.detectConflicts(_timetable);

  Future<void> initialize({bool seedIfEmpty = true}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _settings = await _settingsService.load();
      if (seedIfEmpty) {
        await _database.seedInitialDataIfEmpty();
      }
      await refreshAll();
    } catch (e) {
      _errorMessage = 'Unable to load planner data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshAll() async {
    final results = await Future.wait([
      _database.getCourses(),
      _database.getTasks(),
      _database.getTimetableEntries(),
      _database.getReminders(),
      _database.getSyncLogs(),
    ]);
    _courses = results[0] as List<Course>;
    _tasks = results[1] as List<PlannerTask>;
    _timetable = results[2] as List<TimetableEntry>;
    _reminders = results[3] as List<ReminderItem>;
    _syncLogs = results[4] as List<SyncLog>;
    notifyListeners();
  }

  Course? courseById(int? id) {
    if (id == null) return null;
    for (final course in _courses) {
      if (course.id == id) return course;
    }
    return null;
  }

  // ---- Task Filtering & Queries ----

  void setTaskFilter(TaskFilter filter) {
    _taskFilter = filter;
    notifyListeners();
  }

  void setPriorityFilter(TaskPriority? priority) {
    _priorityFilter = priority;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  List<PlannerTask> filteredTasks({DateTime? clock}) {
    final now = clock ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));
    final q = _searchQuery.trim().toLowerCase();

    return _tasks.where((task) {
      switch (_taskFilter) {
        case TaskFilter.all:
          if (task.isCompleted) return false;
        case TaskFilter.today:
          if (task.isCompleted) return false;
          if (task.dueAt.isBefore(todayStart) ||
              !task.dueAt.isBefore(tomorrowStart)) {
            return false;
          }
        case TaskFilter.upcoming:
          if (task.isCompleted || task.dueAt.isBefore(tomorrowStart)) {
            return false;
          }
        case TaskFilter.completed:
          if (!task.isCompleted) return false;
      }

      if (_priorityFilter != null && task.priority != _priorityFilter) {
        return false;
      }

      if (q.isNotEmpty) {
        final course = courseById(task.courseId);
        final matchesTitle = task.title.toLowerCase().contains(q);
        final matchesDesc = task.description.toLowerCase().contains(q);
        final matchesCourse =
            course != null &&
            (course.code.toLowerCase().contains(q) ||
                course.name.toLowerCase().contains(q));
        if (!matchesTitle && !matchesDesc && !matchesCourse) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  List<PlannerTask> tasksDueToday({DateTime? clock}) {
    final now = clock ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));
    return _tasks
        .where(
          (t) =>
              !t.isCompleted &&
              !t.dueAt.isBefore(todayStart) &&
              t.dueAt.isBefore(tomorrowStart),
        )
        .toList();
  }

  List<PlannerTask> overdueTasks({DateTime? clock}) {
    final now = clock ?? DateTime.now();
    return _tasks.where((t) => t.isOverdue(now)).toList();
  }

  List<TimetableEntry> timetableForWeekday(int weekday) {
    return _timetable.where((entry) => entry.weekday == weekday).toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
  }

  List<ReminderItem> activeUpcomingReminders({DateTime? clock}) {
    final now = clock ?? DateTime.now();
    final windowEnd = now.add(const Duration(hours: 48));
    return _reminders
        .where((r) => !r.isDismissed && !r.scheduledAt.isAfter(windowEnd))
        .toList();
  }

  // ---- CRUD: Courses ----

  Future<Course> saveCourse(Course course) async {
    final saved = course.id == null
        ? await _database.insertCourse(course)
        : (await _database.updateCourse(course) > 0 ? course : course);
    await refreshAll();
    return saved;
  }

  // ---- CRUD: Tasks ----

  Future<PlannerTask> saveTask(PlannerTask task) async {
    final now = DateTime.now();
    final PlannerTask saved;
    if (task.id == null) {
      saved = await _database.insertTask(
        task.copyWith(createdAt: now, updatedAt: now),
      );
    } else {
      saved = task.copyWith(updatedAt: now);
      await _database.updateTask(saved);
    }
    await _reminderService.syncTaskReminder(saved);
    await refreshAll();
    return saved;
  }

  Future<void> toggleTaskCompletion(PlannerTask task) async {
    final nextStatus =
        task.isCompleted ? TaskStatus.todo : TaskStatus.done;
    await saveTask(task.copyWith(status: nextStatus));
  }

  Future<PlannerTask?> deleteTaskWithUndo(PlannerTask task) async {
    if (task.id == null) return null;
    await _reminderService.cancelRemindersForSource(
      ReminderSourceType.task,
      task.id!,
    );
    await _database.deleteTask(task.id!);
    await refreshAll();
    return task;
  }

  Future<void> restoreTask(PlannerTask task) async {
    final restored = await _database.insertTask(task.copyWith());
    await _reminderService.syncTaskReminder(restored);
    await refreshAll();
  }

  // ---- CRUD: Timetable ----

  Future<TimetableEntry> saveTimetableEntry(TimetableEntry entry) async {
    final TimetableEntry saved;
    if (entry.id == null) {
      saved = await _database.insertTimetableEntry(entry);
    } else {
      await _database.updateTimetableEntry(entry);
      saved = entry;
    }
    await _reminderService.syncTimetableReminder(saved);
    await refreshAll();
    return saved;
  }

  Future<void> deleteTimetableEntry(TimetableEntry entry) async {
    if (entry.id == null) return;
    await _reminderService.cancelRemindersForSource(
      ReminderSourceType.timetable,
      entry.id!,
    );
    await _database.deleteTimetableEntry(entry.id!);
    await refreshAll();
  }

  // ---- Reminders ----

  Future<void> dismissReminder(ReminderItem reminder) async {
    await _reminderService.dismissReminder(reminder);
    await refreshAll();
  }

  Future<ReminderItem> triggerQuickTestReminder() async {
    final item = await _reminderService.scheduleReminder(
      ReminderItem(
        title: 'Planner Reminder Active',
        body: 'Cross-platform SQLite and native reminder bridge verified.',
        scheduledAt: DateTime.now().add(const Duration(seconds: 5)),
        sourceType: ReminderSourceType.custom,
      ),
    );
    await refreshAll();
    return item;
  }

  // ---- Timetable Sync ----

  Future<TimetableSyncResult> syncFromIcs(
    String icsContent, {
    String providerName = 'iCalendar (.ics)',
  }) async {
    _isSyncing = true;
    notifyListeners();
    try {
      final result = await _syncService.syncFromIcsString(
        icsContent,
        providerName: providerName,
      );
      await refreshAll();
      return result;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<TimetableSyncResult> syncFromUrl(String url) async {
    _isSyncing = true;
    notifyListeners();
    try {
      final result = await _syncService.syncFromUrl(url);
      await refreshAll();
      return result;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  String exportTimetableAsIcs() => _syncService.exportToIcs(_timetable);

  // ---- Settings & Accessibility ----

  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    await _settingsService.save(next);
    notifyListeners();
  }
}

