import 'package:http/http.dart' as http;

import '../models/sync_log.dart';
import '../models/timetable_entry.dart';
import 'database_service.dart';

/// Result summary returned after a timetable sync pass.
class TimetableSyncResult {
  const TimetableSyncResult({
    required this.importedCount,
    required this.updatedCount,
    required this.conflictsDetected,
    required this.message,
  });

  final int importedCount;
  final int updatedCount;
  final int conflictsDetected;
  final String message;
}

/// Handles RFC 5545 (.ics) iCalendar parsing, exporting, remote feed fetching,
/// deduplication, and overlap detection for weekly class timetables.
class TimetableSyncService {
  TimetableSyncService(this._database, {http.Client? httpClient})
      : _httpClient = httpClient;

  final DatabaseService _database;
  final http.Client? _httpClient;

  static const List<int> _palette = [
    0xFF2563EB,
    0xFF0D9488,
    0xFF7C3AED,
    0xFFD97706,
    0xFFDC2626,
    0xFF0284C7,
  ];

  /// Sample university iCalendar feed users can test or sync directly.
  static String sampleUniversityIcs() {
    return '''BEGIN:VCALENDAR
VERSION:2.0
PRODID:-//Student Planner//University Timetable//EN
BEGIN:VEVENT
UID:univ-se320-tue
SUMMARY:SE 320 - Software Engineering Lecture
LOCATION:Innovation Hall 305
DESCRIPTION:Instructor: Dr. Alan Kim
DTSTART:20260908T140000
DTEND:20260908T153000
RRULE:FREQ=WEEKLY;BYDAY=TU,TH
END:VEVENT
BEGIN:VEVENT
UID:univ-db210-fri
SUMMARY:DB 210 - Database Systems Lab
LOCATION:Tech Wing B12
DESCRIPTION:Instructor: Prof. Sara Alvarez
DTSTART:20260911T100000
DTEND:20260911T113000
RRULE:FREQ=WEEKLY;BYDAY=FR
END:VEVENT
END:VCALENDAR''';
  }

  /// Parses an RFC 5545 iCalendar string into [TimetableEntry] items.
  List<TimetableEntry> parseIcs(String icsContent) {
    final normalized = icsContent.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    // Unfold RFC 5545 continuation lines (lines starting with space or tab).
    final unfoldedLines = <String>[];
    for (final line in normalized.split('\n')) {
      if ((line.startsWith(' ') || line.startsWith('\t')) &&
          unfoldedLines.isNotEmpty) {
        unfoldedLines[unfoldedLines.length - 1] += line.substring(1);
      } else {
        unfoldedLines.add(line);
      }
    }

    final entries = <TimetableEntry>[];
    Map<String, String>? currentEvent;

    for (final rawLine in unfoldedLines) {
      final line = rawLine.trim();
      if (line == 'BEGIN:VEVENT') {
        currentEvent = <String, String>{};
      } else if (line == 'END:VEVENT' && currentEvent != null) {
        entries.addAll(_eventToEntries(currentEvent, entries.length));
        currentEvent = null;
      } else if (currentEvent != null && line.contains(':')) {
        final idx = line.indexOf(':');
        final keyPart = line.substring(0, idx).split(';').first.toUpperCase();
        final valuePart = line.substring(idx + 1).trim();
        currentEvent[keyPart] = valuePart;
      }
    }

    return entries;
  }

  List<TimetableEntry> _eventToEntries(
    Map<String, String> event,
    int colorIndexOffset,
  ) {
    final summary = _unescapeIcsText(event['SUMMARY'] ?? 'Untitled Class');
    final location = _unescapeIcsText(event['LOCATION'] ?? '');
    final description = _unescapeIcsText(event['DESCRIPTION'] ?? '');
    final baseUid = event['UID'];
    final dtStartRaw = event['DTSTART'];
    final dtEndRaw = event['DTEND'];

    if (dtStartRaw == null) return const [];
    final start = _parseIcsDateTime(dtStartRaw);
    if (start == null) return const [];

    final end = dtEndRaw != null
        ? _parseIcsDateTime(dtEndRaw) ?? start.add(const Duration(hours: 1))
        : start.add(const Duration(hours: 1));

    final startMinutes = start.hour * 60 + start.minute;
    var endMinutes = end.hour * 60 + end.minute;
    if (endMinutes <= startMinutes) {
      endMinutes = (startMinutes + 60).clamp(1, 1439);
    }

    final weekdays = _parseWeekdays(event['RRULE'], start.weekday);
    final isRecurring = (event['RRULE'] ?? '').toUpperCase().contains('WEEKLY');

    String courseCode = '';
    String title = summary;
    final splitMatch = RegExp(r'^([A-Za-z]{2,6}\s*\d{2,4})\s*[-:]\s*(.+)$')
        .firstMatch(summary);
    if (splitMatch != null) {
      courseCode = splitMatch.group(1)!.trim();
      title = splitMatch.group(2)!.trim();
    }

    String instructor = '';
    final instructorMatch =
        RegExp(r'Instructor:\s*(.+)', caseSensitive: false).firstMatch(description);
    if (instructorMatch != null) {
      instructor = instructorMatch.group(1)!.trim();
    }

    final color = _palette[(colorIndexOffset + title.hashCode.abs()) % _palette.length];

    return weekdays.map((day) {
      final uid = baseUid != null
          ? '${baseUid}_d$day'
          : 'ics_${title}_${day}_$startMinutes';
      return TimetableEntry(
        title: title,
        courseCode: courseCode,
        room: location,
        instructor: instructor,
        weekday: day,
        startMinutes: startMinutes,
        endMinutes: endMinutes,
        colorValue: color,
        isRecurring: isRecurring,
        syncUid: uid,
        reminderMinutesBefore: 15,
      );
    }).toList();
  }

  /// Exports all [entries] into a valid RFC 5545 `.ics` calendar string.
  String exportToIcs(List<TimetableEntry> entries) {
    final buffer = StringBuffer()
      ..writeln('BEGIN:VCALENDAR')
      ..writeln('VERSION:2.0')
      ..writeln('PRODID:-//Student Planner//Timetable Export//EN');

    // Reference Monday: 2026-09-07
    final referenceMonday = DateTime(2026, 9, 7);

    for (final entry in entries) {
      final dayDate = referenceMonday.add(Duration(days: entry.weekday - 1));
      final start = DateTime(
        dayDate.year,
        dayDate.month,
        dayDate.day,
        entry.startMinutes ~/ 60,
        entry.startMinutes % 60,
      );
      final end = DateTime(
        dayDate.year,
        dayDate.month,
        dayDate.day,
        entry.endMinutes ~/ 60,
        entry.endMinutes % 60,
      );

      final summary = entry.courseCode.isNotEmpty
          ? '${entry.courseCode} - ${entry.title}'
          : entry.title;
      final uid = entry.syncUid ??
          'planner-${entry.id ?? entry.title.hashCode}-d${entry.weekday}';

      buffer
        ..writeln('BEGIN:VEVENT')
        ..writeln('UID:$uid')
        ..writeln('SUMMARY:${_escapeIcsText(summary)}')
        ..writeln('LOCATION:${_escapeIcsText(entry.room)}')
        ..writeln(
          'DESCRIPTION:${_escapeIcsText(entry.instructor.isNotEmpty ? 'Instructor: ${entry.instructor}' : 'Synced from Student Planner')}',
        )
        ..writeln('DTSTART:${_formatIcsDateTime(start)}')
        ..writeln('DTEND:${_formatIcsDateTime(end)}');
      if (entry.isRecurring) {
        buffer.writeln('RRULE:FREQ=WEEKLY;BYDAY=${_icsDayCode(entry.weekday)}');
      }
      buffer.writeln('END:VEVENT');
    }

    buffer.writeln('END:VCALENDAR');
    return buffer.toString();
  }

  /// Imports and deduplicates parsed `.ics` timetable entries into SQLite.
  Future<TimetableSyncResult> syncFromIcsString(
    String icsContent, {
    String providerName = 'iCalendar (.ics)',
    DateTime? clock,
  }) async {
    final parsed = parseIcs(icsContent);
    if (parsed.isEmpty) {
      final now = clock ?? DateTime.now();
      await _database.insertSyncLog(
        SyncLog(
          provider: providerName,
          status: 'warning',
          entriesImported: 0,
          entriesUpdated: 0,
          message: 'No VEVENT timetable entries were found in the feed.',
          syncedAt: now,
        ),
      );
      return const TimetableSyncResult(
        importedCount: 0,
        updatedCount: 0,
        conflictsDetected: 0,
        message: 'No valid class events found in iCalendar data.',
      );
    }

    var imported = 0;
    var updated = 0;

    for (final candidate in parsed) {
      final uid = candidate.syncUid;
      final existing =
          uid != null ? await _database.findTimetableEntryBySyncUid(uid) : null;
      if (existing != null) {
        await _database.updateTimetableEntry(
          candidate.copyWith(id: existing.id, courseId: existing.courseId),
        );
        updated++;
      } else {
        await _database.insertTimetableEntry(candidate);
        imported++;
      }
    }

    final allEntries = await _database.getTimetableEntries();
    final conflicts = detectConflicts(allEntries).length;
    final message =
        'Synced $imported new and $updated updated class sessions ($conflicts conflicts).';

    await _database.insertSyncLog(
      SyncLog(
        provider: providerName,
        status: 'success',
        entriesImported: imported,
        entriesUpdated: updated,
        message: message,
        syncedAt: clock ?? DateTime.now(),
      ),
    );

    return TimetableSyncResult(
      importedCount: imported,
      updatedCount: updated,
      conflictsDetected: conflicts,
      message: message,
    );
  }

  /// Fetches an `.ics` timetable feed from a remote URL and syncs it locally.
  Future<TimetableSyncResult> syncFromUrl(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme) {
      throw const FormatException('Please enter a valid http/https timetable URL.');
    }
    final client = _httpClient ?? http.Client();
    final response = await client
        .get(uri)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await _database.insertSyncLog(
        SyncLog(
          provider: uri.host,
          status: 'error',
          entriesImported: 0,
          entriesUpdated: 0,
          message: 'HTTP ${response.statusCode} while fetching timetable feed.',
          syncedAt: DateTime.now(),
        ),
      );
      throw Exception('Failed to download timetable (HTTP ${response.statusCode}).');
    }
    return syncFromIcsString(
      response.body,
      providerName: uri.host.isNotEmpty ? uri.host : 'Remote iCal Feed',
    );
  }

  /// Returns pairs of overlapping [TimetableEntry] items on the same day.
  static List<(TimetableEntry, TimetableEntry)> detectConflicts(
    List<TimetableEntry> entries,
  ) {
    final conflicts = <(TimetableEntry, TimetableEntry)>[];
    for (var i = 0; i < entries.length; i++) {
      for (var j = i + 1; j < entries.length; j++) {
        if (entries[i].conflictsWith(entries[j])) {
          conflicts.add((entries[i], entries[j]));
        }
      }
    }
    return conflicts;
  }

  static DateTime? _parseIcsDateTime(String raw) {
    final cleaned = raw.replaceAll('Z', '');
    final match = RegExp(
      r'^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})?)?$',
    ).firstMatch(cleaned);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final hour = int.tryParse(match.group(4) ?? '9') ?? 9;
    final minute = int.tryParse(match.group(5) ?? '0') ?? 0;
    return DateTime(year, month, day, hour, minute);
  }

  static List<int> _parseWeekdays(String? rrule, int fallbackWeekday) {
    if (rrule == null || rrule.isEmpty) return [fallbackWeekday];
    final byDayMatch =
        RegExp(r'BYDAY=([A-Z,]+)', caseSensitive: false).firstMatch(rrule);
    if (byDayMatch == null) return [fallbackWeekday];
    const map = {
      'MO': DateTime.monday,
      'TU': DateTime.tuesday,
      'WE': DateTime.wednesday,
      'TH': DateTime.thursday,
      'FR': DateTime.friday,
      'SA': DateTime.saturday,
      'SU': DateTime.sunday,
    };
    final days = byDayMatch
        .group(1)!
        .toUpperCase()
        .split(',')
        .map((code) => map[code.trim()])
        .whereType<int>()
        .toList();
    return days.isEmpty ? [fallbackWeekday] : days;
  }

  static String _icsDayCode(int weekday) {
    const codes = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
    return codes[(weekday - 1).clamp(0, 6)];
  }

  static String _formatIcsDateTime(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}${two(dt.month)}${two(dt.day)}T${two(dt.hour)}${two(dt.minute)}00';
  }

  static String _escapeIcsText(String text) {
    return text
        .replaceAll('\\', '\\\\')
        .replaceAll(',', '\\,')
        .replaceAll(';', '\\;')
        .replaceAll('\n', '\\n');
  }

  static String _unescapeIcsText(String text) {
    return text
        .replaceAll('\\n', '\n')
        .replaceAll('\\,', ',')
        .replaceAll('\\;', ';')
        .replaceAll('\\\\', '\\');
  }
}

