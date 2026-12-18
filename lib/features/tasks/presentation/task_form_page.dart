import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../domain/task.dart';
import 'priority_style.dart';
import 'task_providers.dart';

/// Used for both creating (task == null) and editing a task.
class TaskFormPage extends ConsumerStatefulWidget {
  const TaskFormPage({super.key, this.task});
  final Task? task;

  @override
  ConsumerState<TaskFormPage> createState() => _TaskFormPageState();
}

class _TaskFormPageState extends ConsumerState<TaskFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late DateTime _dueDate; // date AND time
  late Priority _priority;

  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _title = TextEditingController(text: t?.title ?? '');
    _description = TextEditingController(text: t?.description ?? '');
    final now = DateTime.now();
    // New tasks default to the next full hour.
    _dueDate = t?.dueDate ?? DateTime(now.year, now.month, now.day, now.hour + 1);
    _priority = t?.priority ?? Priority.medium;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() => _dueDate = DateTime(
          picked.year, picked.month, picked.day, _dueDate.hour, _dueDate.minute));
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueDate),
    );
    if (picked != null) {
      setState(() => _dueDate = DateTime(_dueDate.year, _dueDate.month,
          _dueDate.day, picked.hour, picked.minute));
    }
  }

  String get _reminderHint {
    final left = _dueDate.difference(DateTime.now());
    if (left > const Duration(hours: 1)) {
      return 'Reminders: 1 hour and 10 minutes before';
    }
    if (left > const Duration(minutes: 10)) {
      return 'Reminder: 10 minutes before';
    }
    return 'Due time is too close, so no reminders will be sent';
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final base = widget.task;
    final task = Task(
      id: base?.id ?? '',
      title: _title.text.trim(),
      description: _description.text.trim(),
      dueDate: _dueDate,
      priority: _priority,
      isCompleted: base?.isCompleted ?? false,
    );
    // Not awaited on purpose: Firestore applies the write locally right away
    // (works offline); errors are surfaced by the list page's listener.
    ref.read(taskControllerProvider.notifier).save(task);
    Navigator.of(context).pop();
  }

  void _delete() {
    final task = widget.task!;
    final controller = ref.read(taskControllerProvider.notifier);
    controller.delete(task.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: const Text('Task deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => controller.restore(task),
        ),
      ));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit task' : 'New task'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: (v) => Validators.required(v, 'Title'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _description,
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 3,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: InkWell(
                            onTap: _pickDate,
                            borderRadius: BorderRadius.circular(12),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Due date',
                                suffixIcon: Icon(Icons.calendar_month_outlined),
                              ),
                              child: Text(
                                  DateFormat('EEE, d MMM y').format(_dueDate)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: InkWell(
                            onTap: _pickTime,
                            borderRadius: BorderRadius.circular(12),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Time',
                                suffixIcon: Icon(Icons.schedule_rounded),
                              ),
                              child: Text(
                                  TimeOfDay.fromDateTime(_dueDate).format(context)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (!(widget.task?.isCompleted ?? false)) ...[
                      const SizedBox(height: 8),
                      Row(children: [
                        Icon(Icons.notifications_active_outlined,
                            size: 16, color: scheme.onSurfaceVariant),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(_reminderHint,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant)),
                        ),
                      ]),
                    ],
                    const SizedBox(height: 20),
                    Text('Priority',
                        style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    SegmentedButton<Priority>(
                      showSelectedIcon: false,
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor:
                            _priority.color.withAlpha(context.isDark ? 140 : 90),
                        selectedForegroundColor: scheme.onSurface,
                      ),
                      segments: [
                        for (final p in Priority.values)
                          ButtonSegment(
                            value: p,
                            icon: CircleAvatar(
                                radius: 5, backgroundColor: p.color),
                            label: Text(p.label),
                          ),
                      ],
                      selected: {_priority},
                      onSelectionChanged: (s) =>
                          setState(() => _priority = s.first),
                    ),
                    const SizedBox(height: 32),
                    FilledButton(
                      onPressed: _save,
                      child: Text(_isEditing ? 'Save changes' : 'Create task'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}