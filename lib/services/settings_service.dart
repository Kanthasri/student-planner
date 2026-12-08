import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// Persists accessibility, theme, reminder, and timetable sync preferences.
class SettingsService {
  static const _themeKey = 'theme_mode';
  static const _highContrastKey = 'high_contrast';
  static const _fontScaleKey = 'font_scale';
  static const _reduceMotionKey = 'reduce_motion';
  static const _defaultReminderKey = 'default_reminder_minutes';
  static const _syncUrlKey = 'timetable_sync_url';
  static const _autoSyncKey = 'auto_sync_enabled';

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt(_themeKey) ?? ThemeMode.system.index;
    return AppSettings(
      themeMode: ThemeMode.values[themeIndex.clamp(0, ThemeMode.values.length - 1)],
      highContrast: prefs.getBool(_highContrastKey) ?? false,
      fontScale: (prefs.getDouble(_fontScaleKey) ?? 1.0).clamp(0.85, 1.45),
      reduceMotion: prefs.getBool(_reduceMotionKey) ?? false,
      defaultReminderMinutes: prefs.getInt(_defaultReminderKey) ?? 30,
      timetableSyncUrl: prefs.getString(_syncUrlKey) ?? '',
      autoSyncEnabled: prefs.getBool(_autoSyncKey) ?? false,
    );
  }

  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_themeKey, settings.themeMode.index);
    await prefs.setBool(_highContrastKey, settings.highContrast);
    await prefs.setDouble(_fontScaleKey, settings.fontScale);
    await prefs.setBool(_reduceMotionKey, settings.reduceMotion);
    await prefs.setInt(_defaultReminderKey, settings.defaultReminderMinutes);
    await prefs.setString(_syncUrlKey, settings.timetableSyncUrl);
    await prefs.setBool(_autoSyncKey, settings.autoSyncEnabled);
  }
}

