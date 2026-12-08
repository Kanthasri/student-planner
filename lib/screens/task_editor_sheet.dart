import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/course.dart';
import '../models/planner_task.dart';

/// Accessible modal sheet for creating or editing a student task and its reminder.
class TaskEditorSheet extends StatefulWidget {
  const TaskEditorSheet({
    super.key,
    this.existingTask,
    required this.courses,
    required this.defaultReminderMinutes,
  });

  final PlannerTask? existingTask;
  final List<Course> courses;
  final int defaultReminderMinutes;

  static Future<PlannerTask?> show(
    BuildContext context, {
    PlannerTask? existingTask,
    required List<Course> courses,
    required int defaultReminderMinutes,
  }) {
    return showModalBottomSheet<PlannerTask>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TaskEditorSheet(
        existingTask: existingTask,
        courses: courses,
        defaultReminderMinutes: defaultReminderMinutes,
      ),
    );
  }

  @override
  State<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<TaskEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late DateTime _dueAt;
  late TaskPriority _priority;
  late TaskStatus _status;
  int? _courseId;
  int? _reminderMinutes;

  static const List<int?> _reminderOptions = [null, 15, 30, 60, 120, 1440];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTask;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _dueAt = existing?.dueAt ??
        DateTime.now().add(const Duration(hours: 4));
    _priority = existing?.priority ?? TaskPriority.medium;
    _status = existing?.status ?? TaskStatus.todo;
    _courseId = existing?.courseId;
    _reminderMinutes = existing != null
        ? existing.reminderMinutesBefore
        : widget.defaultReminderMinutes;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _dueAt,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt),
    );
    if (!mounted) return;
    setState(() {
      _dueAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime?.hour ?? _dueAt.hour,
        pickedTime?.minute ?? _dueAt.minute,
      );
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final now = DateTime.now();
    final existing = widget.existingTask;
    final task = PlannerTask(
      id: existing?.id,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      courseId: _courseId,
      dueAt: _dueAt,
      priority: _priority,
      status: _status,
      reminderMinutesBefore: _reminderMinutes,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    Navigator.of(context).pop(task);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEditing = widget.existingTask != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        isEditing ? 'Edit Task' : 'New Task',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Task Title',
                  hintText: 'e.g., Submit Operating Systems Lab 2',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a task title.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes / Details (Optional)',
                  hintText: 'Chapters, rubric links, or study checklist',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: _courseId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Course'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text(
                      'General / No Course',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ...widget.courses.map(
                    (course) => DropdownMenuItem<int?>(
                      value: course.id,
                      child: Text(
                        '${course.code} · ${course.name}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _courseId = value),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDueDate,
                icon: const Icon(Icons.event),
                label: Text(
                  'Due: ${DateFormat('EEE, MMM d, y · h:mm a').format(_dueAt)}',
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Priority',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TaskPriority.values.map((p) {
                  return ChoiceChip(
                    label: Text(p.label),
                    selected: _priority == p,
                    onSelected: (_) => setState(() => _priority = p),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int?>(
                initialValue: _reminderOptions.contains(_reminderMinutes)
                    ? _reminderMinutes
                    : 30,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Reminder',
                  prefixIcon: Icon(Icons.notifications_active_outlined),
                ),
                items: _reminderOptions.map((minutes) {
                  final label = switch (minutes) {
                    null => 'No reminder',
                    15 => '15 minutes before',
                    30 => '30 minutes before',
                    60 => '1 hour before',
                    120 => '2 hours before',
                    1440 => '1 day before',
                    _ => '$minutes minutes before',
                  };
                  return DropdownMenuItem<int?>(
                    value: minutes,
                    child: Text(label),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _reminderMinutes = value),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check),
                label: Text(isEditing ? 'Save Changes' : 'Add Task'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

