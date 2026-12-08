import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/timetable_entry.dart';

/// Accessible modal sheet for creating or editing a weekly timetable class session.
class TimetableEditorSheet extends StatefulWidget {
  const TimetableEditorSheet({
    super.key,
    this.existingEntry,
    required this.initialWeekday,
    required this.courses,
  });

  final TimetableEntry? existingEntry;
  final int initialWeekday;
  final List<Course> courses;

  static Future<TimetableEntry?> show(
    BuildContext context, {
    TimetableEntry? existingEntry,
    required int initialWeekday,
    required List<Course> courses,
  }) {
    return showModalBottomSheet<TimetableEntry>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TimetableEditorSheet(
        existingEntry: existingEntry,
        initialWeekday: initialWeekday,
        courses: courses,
      ),
    );
  }

  @override
  State<TimetableEditorSheet> createState() => _TimetableEditorSheetState();
}

class _TimetableEditorSheetState extends State<TimetableEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _codeController;
  late final TextEditingController _roomController;
  late final TextEditingController _instructorController;

  late int _weekday;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  int? _courseId;
  int _colorValue = 0xFF0D9488;
  bool _isRecurring = true;
  int? _reminderMinutes = 15;
  String? _timeError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEntry;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _codeController = TextEditingController(text: existing?.courseCode ?? '');
    _roomController = TextEditingController(text: existing?.room ?? '');
    _instructorController = TextEditingController(
      text: existing?.instructor ?? '',
    );
    _weekday = existing?.weekday ?? widget.initialWeekday;
    final startMin = existing?.startMinutes ?? (9 * 60);
    final endMin = existing?.endMinutes ?? (10 * 60);
    _startTime = TimeOfDay(hour: startMin ~/ 60, minute: startMin % 60);
    _endTime = TimeOfDay(hour: endMin ~/ 60, minute: endMin % 60);
    _courseId = existing?.courseId;
    _colorValue = existing?.colorValue ?? 0xFF0D9488;
    _isRecurring = existing?.isRecurring ?? true;
    _reminderMinutes = existing?.reminderMinutesBefore ?? 15;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _codeController.dispose();
    _roomController.dispose();
    _instructorController.dispose();
    super.dispose();
  }

  int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
      _timeError = null;
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final startMin = _toMinutes(_startTime);
    final endMin = _toMinutes(_endTime);
    if (endMin <= startMin) {
      setState(() => _timeError = 'End time must be after start time.');
      return;
    }

    final existing = widget.existingEntry;
    Navigator.of(context).pop(
      TimetableEntry(
        id: existing?.id,
        courseId: _courseId,
        title: _titleController.text.trim(),
        courseCode: _codeController.text.trim(),
        room: _roomController.text.trim(),
        instructor: _instructorController.text.trim(),
        weekday: _weekday,
        startMinutes: startMin,
        endMinutes: endMin,
        colorValue: _colorValue,
        isRecurring: _isRecurring,
        syncUid: existing?.syncUid,
        reminderMinutesBefore: _reminderMinutes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEditing = widget.existingEntry != null;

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
                        isEditing ? 'Edit Class Session' : 'Add Class Session',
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
                decoration: const InputDecoration(
                  labelText: 'Session Title',
                  hintText: 'e.g., Operating Systems Lecture',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Please enter a session title.'
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _codeController,
                      decoration: const InputDecoration(
                        labelText: 'Course Code',
                        hintText: 'CS 350',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _roomController,
                      decoration: const InputDecoration(
                        labelText: 'Room / Link',
                        hintText: 'Hall 201',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _instructorController,
                decoration: const InputDecoration(
                  labelText: 'Instructor (Optional)',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _weekday,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Day of Week'),
                items: List.generate(7, (i) {
                  final day = i + 1;
                  return DropdownMenuItem(
                    value: day,
                    child: Text(TimetableEntry.weekdayName(day)),
                  );
                }),
                onChanged: (v) {
                  if (v != null) setState(() => _weekday = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isStart: true),
                      icon: const Icon(Icons.schedule),
                      label: Text(
                        'Start: ${TimetableEntry.formatMinutes(_toMinutes(_startTime))}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isStart: false),
                      icon: const Icon(Icons.schedule_outlined),
                      label: Text(
                        'End: ${TimetableEntry.formatMinutes(_toMinutes(_endTime))}',
                      ),
                    ),
                  ),
                ],
              ),
              if (_timeError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _timeError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Repeat weekly'),
                value: _isRecurring,
                onChanged: (v) => setState(() => _isRecurring = v),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check),
                label: Text(isEditing ? 'Save Class' : 'Add to Timetable'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

