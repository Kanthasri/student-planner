import 'package:flutter/material.dart';

/// Represents a weekly class or lab session on the student's timetable.
class TimetableEntry {
  const TimetableEntry({
    this.id,
    this.courseId,
    required this.title,
    this.courseCode = '',
    this.room = '',
    this.instructor = '',
    required this.weekday,
    required this.startMinutes,
    required this.endMinutes,
    this.colorValue = 0xFF0D9488,
    this.isRecurring = true,
    this.syncUid,
    this.reminderMinutesBefore = 15,
  });

  final int? id;
  final int? courseId;
  final String title;
  final String courseCode;
  final String room;
  final String instructor;

  /// ISO weekday: 1 = Monday ... 7 = Sunday.
  final int weekday;

  /// Minutes from midnight (0..1439).
  final int startMinutes;

  /// Minutes from midnight (1..1440).
  final int endMinutes;

  final int colorValue;
  final bool isRecurring;
  final String? syncUid;
  final int? reminderMinutesBefore;

  Color get color => Color(colorValue);

  int get durationMinutes => endMinutes - startMinutes;

  String get formattedTimeRange =>
      '${formatMinutes(startMinutes)} - ${formatMinutes(endMinutes)}';

  static String formatMinutes(int totalMinutes) {
    final clamped = totalMinutes.clamp(0, 1439);
    final hour = clamped ~/ 60;
    final minute = clamped % 60;
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final minuteStr = minute.toString().padLeft(2, '0');
    return '$displayHour:$minuteStr $period';
  }

  static String weekdayName(int weekday, {bool short = false}) {
    const fullNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const shortNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final index = (weekday - 1).clamp(0, 6);
    return short ? shortNames[index] : fullNames[index];
  }

  /// Checks whether this entry overlaps in time with [other] on the same weekday.
  bool conflictsWith(TimetableEntry other) {
    if (weekday != other.weekday) return false;
    if (id != null && other.id != null && id == other.id) return false;
    return startMinutes < other.endMinutes && other.startMinutes < endMinutes;
  }

  /// Computes the next occurrence DateTime relative to [from].
  DateTime nextOccurrence(DateTime from) {
    final startHour = startMinutes ~/ 60;
    final startMin = startMinutes % 60;
    var daysAhead = (weekday - from.weekday) % 7;
    var candidate = DateTime(
      from.year,
      from.month,
      from.day + daysAhead,
      startHour,
      startMin,
    );
    if (candidate.isBefore(from)) {
      candidate = candidate.add(const Duration(days: 7));
    }
    return candidate;
  }

  TimetableEntry copyWith({
    int? id,
    int? courseId,
    bool clearCourseId = false,
    String? title,
    String? courseCode,
    String? room,
    String? instructor,
    int? weekday,
    int? startMinutes,
    int? endMinutes,
    int? colorValue,
    bool? isRecurring,
    String? syncUid,
    int? reminderMinutesBefore,
    bool clearReminder = false,
  }) {
    return TimetableEntry(
      id: id ?? this.id,
      courseId: clearCourseId ? null : (courseId ?? this.courseId),
      title: title ?? this.title,
      courseCode: courseCode ?? this.courseCode,
      room: room ?? this.room,
      instructor: instructor ?? this.instructor,
      weekday: weekday ?? this.weekday,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      colorValue: colorValue ?? this.colorValue,
      isRecurring: isRecurring ?? this.isRecurring,
      syncUid: syncUid ?? this.syncUid,
      reminderMinutesBefore: clearReminder
          ? null
          : (reminderMinutesBefore ?? this.reminderMinutesBefore),
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'course_id': courseId,
      'title': title,
      'course_code': courseCode,
      'room': room,
      'instructor': instructor,
      'weekday': weekday,
      'start_minutes': startMinutes,
      'end_minutes': endMinutes,
      'color_value': colorValue,
      'is_recurring': isRecurring ? 1 : 0,
      'sync_uid': syncUid,
      'reminder_minutes_before': reminderMinutesBefore,
    };
  }

  factory TimetableEntry.fromMap(Map<String, Object?> map) {
    return TimetableEntry(
      id: map['id'] as int?,
      courseId: map['course_id'] as int?,
      title: map['title'] as String,
      courseCode: (map['course_code'] as String?) ?? '',
      room: (map['room'] as String?) ?? '',
      instructor: (map['instructor'] as String?) ?? '',
      weekday: map['weekday'] as int,
      startMinutes: map['start_minutes'] as int,
      endMinutes: map['end_minutes'] as int,
      colorValue: (map['color_value'] as int?) ?? 0xFF0D9488,
      isRecurring: (map['is_recurring'] as int? ?? 1) == 1,
      syncUid: map['sync_uid'] as String?,
      reminderMinutesBefore: map['reminder_minutes_before'] as int?,
    );
  }
}

