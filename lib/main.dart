import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'services/database_service.dart';
import 'services/reminder_service.dart';
import 'services/settings_service.dart';
import 'services/timetable_sync_service.dart';
import 'state/planner_controller.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final databaseService = DatabaseService();
  final controller = PlannerController(
    databaseService: databaseService,
    reminderService: ReminderService(databaseService),
    timetableSyncService: TimetableSyncService(databaseService),
    settingsService: SettingsService(),
  )..initialize();

  runApp(StudentPlannerApp(controller: controller));
}

/// Root widget applying theme, high-contrast mode, motion preferences, and font scaling.
class StudentPlannerApp extends StatelessWidget {
  const StudentPlannerApp({super.key, required this.controller});

  final PlannerController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final settings = controller.settings;
        return MaterialApp(
          title: 'Student Planner',
          debugShowCheckedModeBanner: false,
          themeMode: settings.themeMode,
          theme: AppTheme.buildLight(
            highContrast: settings.highContrast,
            reduceMotion: settings.reduceMotion,
          ),
          darkTheme: AppTheme.buildDark(
            highContrast: settings.highContrast,
            reduceMotion: settings.reduceMotion,
          ),
          builder: (context, child) {
            final media = MediaQuery.of(context);
            final combinedScale =
                media.textScaler.scale(1.0) * settings.fontScale;
            return MediaQuery(
              data: media.copyWith(
                textScaler: TextScaler.linear(combinedScale.clamp(0.85, 2.0)),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: HomeShell(controller: controller),
        );
      },
    );
  }
}
