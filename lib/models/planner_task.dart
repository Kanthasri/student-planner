/// Priority level for student tasks.
enum TaskPriority {
  low('Low', 0),
  medium('Medium', 1),
  high('High', 2),
  urgent('Urgent', 3);

  const TaskPriority(this.label, this.weight);

  final String label;
  final int weight;

  static TaskPriority fromString(String value) {
    return TaskPriority.values.firstWhere(
      (p) => p.name == value,
      orElse: () => TaskPriority.medium,
    );
  }
}

/// Completion workflow status for a task.
enum TaskStatus {
  todo('To Do'),
  inProgress('In Progress'),
  done('Completed');

  const TaskStatus(this.label);

  final String label;

  static TaskStatus fromString(String value) {
    return TaskStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => TaskStatus.todo,
    );
  }
}

/// Represents a student assignment, exam prep item, or study task.
class PlannerTask {
  const PlannerTask({
    this.id,
    required this.title,
    this.description = '',
    this.courseId,
    required this.dueAt,
    this.priority = TaskPriority.medium,
    this.status = TaskStatus.todo,
    this.reminderMinutesBefore,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String title;
  final String description;
  final int? courseId;
  final DateTime dueAt;
  final TaskPriority priority;
  final TaskStatus status;
  final int? reminderMinutesBefore;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCompleted => status == TaskStatus.done;

  bool isOverdue(DateTime now) => !isCompleted && dueAt.isBefore(now);

  DateTime? get reminderAt {
    final minutes = reminderMinutesBefore;
    if (minutes == null) return null;
    return dueAt.subtract(Duration(minutes: minutes));
  }

  PlannerTask copyWith({
    int? id,
    String? title,
    String? description,
    int? courseId,
    bool clearCourseId = false,
    DateTime? dueAt,
    TaskPriority? priority,
    TaskStatus? status,
    int? reminderMinutesBefore,
    bool clearReminder = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PlannerTask(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      courseId: clearCourseId ? null : (courseId ?? this.courseId),
      dueAt: dueAt ?? this.dueAt,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      reminderMinutesBefore: clearReminder
          ? null
          : (reminderMinutesBefore ?? this.reminderMinutesBefore),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'description': description,
      'course_id': courseId,
      'due_at': dueAt.toIso8601String(),
      'priority': priority.name,
      'status': status.name,
      'reminder_minutes_before': reminderMinutesBefore,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory PlannerTask.fromMap(Map<String, Object?> map) {
    return PlannerTask(
      id: map['id'] as int?,
      title: map['title'] as String,
      description: (map['description'] as String?) ?? '',
      courseId: map['course_id'] as int?,
      dueAt: DateTime.parse(map['due_at'] as String),
      priority: TaskPriority.fromString(
        (map['priority'] as String?) ?? 'medium',
      ),
      status: TaskStatus.fromString((map['status'] as String?) ?? 'todo'),
      reminderMinutesBefore: map['reminder_minutes_before'] as int?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}

