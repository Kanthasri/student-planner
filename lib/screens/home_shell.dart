import 'package:flutter/material.dart';

import '../state/planner_controller.dart';
import 'settings_screen.dart';
import 'task_editor_sheet.dart';
import 'tasks_screen.dart';
import 'timetable_editor_sheet.dart';
import 'timetable_screen.dart';
import 'today_screen.dart';

/// Responsive top-level navigation shell hosting Today, Tasks, Timetable, and Settings.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final PlannerController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  static const _titles = ['Today', 'Tasks', 'Timetable', 'Settings'];

  Future<void> _handleFabAction() async {
    if (_selectedIndex == 2) {
      final created = await TimetableEditorSheet.show(
        context,
        initialWeekday: DateTime.now().weekday,
        courses: widget.controller.courses,
      );
      if (created != null) {
        await widget.controller.saveTimetableEntry(created);
      }
      return;
    }

    final created = await TaskEditorSheet.show(
      context,
      courses: widget.controller.courses,
      defaultReminderMinutes: widget.controller.settings.defaultReminderMinutes,
    );
    if (created != null) {
      await widget.controller.saveTask(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        if (widget.controller.isLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final pages = [
          TodayScreen(
            controller: widget.controller,
            onNavigateToTasks: () => setState(() => _selectedIndex = 1),
            onNavigateToTimetable: () => setState(() => _selectedIndex = 2),
          ),
          TasksScreen(controller: widget.controller),
          TimetableScreen(controller: widget.controller),
          SettingsScreen(controller: widget.controller),
        ];

        final isWide = MediaQuery.of(context).size.width >= 760;

        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_selectedIndex]),
            actions: [
              if (widget.controller.errorMessage != null)
                IconButton(
                  tooltip: widget.controller.errorMessage,
                  icon: const Icon(Icons.error_outline),
                  onPressed: widget.controller.refreshAll,
                ),
            ],
          ),
          body: Row(
            children: [
              if (isWide)
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) =>
                      setState(() => _selectedIndex = i),
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.today_outlined),
                      selectedIcon: Icon(Icons.today),
                      label: Text('Today'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.check_box_outlined),
                      selectedIcon: Icon(Icons.check_box),
                      label: Text('Tasks'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.calendar_view_week_outlined),
                      selectedIcon: Icon(Icons.calendar_view_week),
                      label: Text('Timetable'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.tune_outlined),
                      selectedIcon: Icon(Icons.tune),
                      label: Text('Settings'),
                    ),
                  ],
                ),
              Expanded(child: pages[_selectedIndex]),
            ],
          ),
          floatingActionButton: _selectedIndex == 3
              ? null
              : FloatingActionButton.extended(
                  onPressed: _handleFabAction,
                  icon: const Icon(Icons.add),
                  label: Text(_selectedIndex == 2 ? 'Add Class' : 'Add Task'),
                ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) =>
                      setState(() => _selectedIndex = i),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.today_outlined),
                      selectedIcon: Icon(Icons.today),
                      label: 'Today',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.check_box_outlined),
                      selectedIcon: Icon(Icons.check_box),
                      label: 'Tasks',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.calendar_view_week_outlined),
                      selectedIcon: Icon(Icons.calendar_view_week),
                      label: 'Timetable',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.tune_outlined),
                      selectedIcon: Icon(Icons.tune),
                      label: 'Settings',
                    ),
                  ],
                ),
        );
      },
    );
  }
}

