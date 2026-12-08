/// Source category of a scheduled reminder.
enum ReminderSourceType {
  task('Task'),
  timetable('Class'),
  custom('Custom');

  const ReminderSourceType(this.label);

  final String label;

  static ReminderSourceType fromString(String value) {
    return ReminderSourceType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => ReminderSourceType.custom,
    );
  }
}

/// Persisted reminder record backed by local SQLite and native platform alarms.
class ReminderItem {
  const ReminderItem({
    this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.sourceType,
    this.sourceId,
    this.isTriggered = false,
    this.isDismissed = false,
  });

  final int? id;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final ReminderSourceType sourceType;
  final int? sourceId;
  final bool isTriggered;
  final bool isDismissed;

  bool isDueAt(DateTime now) =>
      !isDismissed && !scheduledAt.isAfter(now);

  ReminderItem copyWith({
    int? id,
    String? title,
    String? body,
    DateTime? scheduledAt,
    ReminderSourceType? sourceType,
    int? sourceId,
    bool? isTriggered,
    bool? isDismissed,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      sourceType: sourceType ?? this.sourceType,
      sourceId: sourceId ?? this.sourceId,
      isTriggered: isTriggered ?? this.isTriggered,
      isDismissed: isDismissed ?? this.isDismissed,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'body': body,
      'scheduled_at': scheduledAt.toIso8601String(),
      'source_type': sourceType.name,
      'source_id': sourceId,
      'is_triggered': isTriggered ? 1 : 0,
      'is_dismissed': isDismissed ? 1 : 0,
    };
  }

  factory ReminderItem.fromMap(Map<String, Object?> map) {
    return ReminderItem(
      id: map['id'] as int?,
      title: map['title'] as String,
      body: map['body'] as String,
      scheduledAt: DateTime.parse(map['scheduled_at'] as String),
      sourceType: ReminderSourceType.fromString(
        (map['source_type'] as String?) ?? 'custom',
      ),
      sourceId: map['source_id'] as int?,
      isTriggered: (map['is_triggered'] as int? ?? 0) == 1,
      isDismissed: (map['is_dismissed'] as int? ?? 0) == 1,
    );
  }
}

