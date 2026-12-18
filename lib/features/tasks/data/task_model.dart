import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/task.dart';

class TaskModel extends Task {
  const TaskModel({
    required super.id,
    required super.title,
    required super.description,
    required super.dueDate,
    required super.priority,
    super.isCompleted,
  });

  factory TaskModel.fromEntity(Task t) => TaskModel(
        id: t.id,
        title: t.title,
        description: t.description,
        dueDate: t.dueDate,
        priority: t.priority,
        isCompleted: t.isCompleted,
      );

  factory TaskModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return TaskModel(
      id: doc.id,
      title: d['title'] as String? ?? '',
      description: d['description'] as String? ?? '',
      dueDate: (d['dueDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      priority: Priority.values.firstWhere(
        (p) => p.name == d['priority'],
        orElse: () => Priority.medium,
      ),
      isCompleted: d['isCompleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'description': description,
        'dueDate': Timestamp.fromDate(dueDate),
        'priority': priority.name,
        'isCompleted': isCompleted,
      };
}
