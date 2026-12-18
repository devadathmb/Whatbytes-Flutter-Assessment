import 'package:equatable/equatable.dart';

enum Priority {
  low,
  medium,
  high;

  String get label => name[0].toUpperCase() + name.substring(1);
}

class Task extends Equatable {
  const Task({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.priority,
    this.isCompleted = false,
  });

  /// Empty string means "not saved yet".
  final String id;
  final String title;
  final String description;
  final DateTime dueDate;
  final Priority priority;
  final bool isCompleted;

  Task copyWith({
    String? title,
    String? description,
    DateTime? dueDate,
    Priority? priority,
    bool? isCompleted,
  }) =>
      Task(
        id: id,
        title: title ?? this.title,
        description: description ?? this.description,
        dueDate: dueDate ?? this.dueDate,
        priority: priority ?? this.priority,
        isCompleted: isCompleted ?? this.isCompleted,
      );

  @override
  List<Object?> get props =>
      [id, title, description, dueDate, priority, isCompleted];
}
