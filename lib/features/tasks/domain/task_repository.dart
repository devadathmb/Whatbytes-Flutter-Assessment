import 'task.dart';

abstract class TaskRepository {
  /// Emits the user's tasks sorted by due date (earliest first).
  Stream<List<Task>> watchTasks(String userId);
  Future<void> addTask(String userId, Task task);
  Future<void> updateTask(String userId, Task task);
  Future<void> deleteTask(String userId, String taskId);
  Future<void> setCompleted(String userId, String taskId, bool value);
}
