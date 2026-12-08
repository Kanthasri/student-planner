import 'package:flutter/material.dart';

/// Represents an academic course or subject that tasks and timetable entries belong to.
class Course {
  const Course({
    this.id,
    required this.code,
    required this.name,
    this.instructor = '',
    this.colorValue = 0xFF2563EB,
    this.creditHours = 3,
  });

  final int? id;
  final String code;
  final String name;
  final String instructor;
  final int colorValue;
  final int creditHours;

  Color get color => Color(colorValue);

  Course copyWith({
    int? id,
    String? code,
    String? name,
    String? instructor,
    int? colorValue,
    int? creditHours,
  }) {
    return Course(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      instructor: instructor ?? this.instructor,
      colorValue: colorValue ?? this.colorValue,
      creditHours: creditHours ?? this.creditHours,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'code': code,
      'name': name,
      'instructor': instructor,
      'color_value': colorValue,
      'credit_hours': creditHours,
    };
  }

  factory Course.fromMap(Map<String, Object?> map) {
    return Course(
      id: map['id'] as int?,
      code: map['code'] as String,
      name: map['name'] as String,
      instructor: (map['instructor'] as String?) ?? '',
      colorValue: (map['color_value'] as int?) ?? 0xFF2563EB,
      creditHours: (map['credit_hours'] as int?) ?? 3,
    );
  }
}

