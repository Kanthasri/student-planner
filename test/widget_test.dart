import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:student_planner/main.dart';
import 'package:student_planner/services/database_service.dart';
import 'package:student_planner/services/reminder_service.dart';
import 'package:student_planner/services/settings_service.dart';
import 'package:student_planner/services/timetable_sync_service.dart';
import 'package:student_planner/state/planner_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseService databaseService;
  late PlannerController controller;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    databaseService = DatabaseService(customPath: inMemoryDatabasePath);
    controller = PlannerController(
      databaseService: databaseService,
      reminderService: ReminderService(databaseService),
      timetableSyncService: TimetableSyncService(databaseService),
      settingsService: SettingsService(),
    );
    await controller.initialize();
  });

  tearDown(() async {
    await databaseService.close();
  });

  testWidgets('StudentPlannerApp renders navigation tabs and creates a task', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(StudentPlannerApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Academic Overview'), findsOneWidget);

    // Navigate to Tasks tab.
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
    expect(find.text('Submit Graph Traversal Lab 4'), findsOneWidget);

    // Open Add Task modal and create a new task.
    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Task Title'),
      'Prepare HCI Accessibility Demo',
    );
    final saveTaskButton = find.widgetWithText(FilledButton, 'Add Task');
    await tester.ensureVisible(saveTaskButton);
    await tester.pumpAndSettle();
    await tester.tap(saveTaskButton);
    await tester.pumpAndSettle();
    expect(find.text('New Task'), findsNothing);
    for (var i = 0; i < 20; i++) {
      if (controller.tasks.any(
        (t) => t.title == 'Prepare HCI Accessibility Demo',
      )) {
        break;
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(
      controller.tasks.map((t) => t.title),
      contains('Prepare HCI Accessibility Demo'),
    );
    expect(find.text('Prepare HCI Accessibility Demo'), findsOneWidget);

    // Navigate to Timetable tab and verify Week toggle.
    await tester.tap(find.text('Timetable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(find.text('Algorithms Lecture'), findsOneWidget);

    // Navigate to Settings tab and toggle High Contrast Mode.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('High Contrast Mode'));
    await tester.pumpAndSettle();
    expect(controller.settings.highContrast, isTrue);
  });
}
