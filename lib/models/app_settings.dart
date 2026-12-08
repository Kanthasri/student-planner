import 'package:flutter/material.dart';

/// Persisted user preferences for accessibility, theme, reminders, and timetable sync.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.highContrast = false,
    this.fontScale = 1.0,
    this.reduceMotion = false,
    this.defaultReminderMinutes = 30,
    this.timetableSyncUrl = '',
    this.autoSyncEnabled = false,
  });

  final ThemeMode themeMode;
  final bool highContrast;
  final double fontScale;
  final bool reduceMotion;
  final int defaultReminderMinutes;
  final String timetableSyncUrl;
  final bool autoSyncEnabled;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? highContrast,
    double? fontScale,
    bool? reduceMotion,
    int? defaultReminderMinutes,
    String? timetableSyncUrl,
    bool? autoSyncEnabled,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      highContrast: highContrast ?? this.highContrast,
      fontScale: fontScale ?? this.fontScale,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      defaultReminderMinutes:
          defaultReminderMinutes ?? this.defaultReminderMinutes,
      timetableSyncUrl: timetableSyncUrl ?? this.timetableSyncUrl,
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
    );
  }
}

