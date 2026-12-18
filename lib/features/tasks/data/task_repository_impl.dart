import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/failures.dart';
import '../domain/task.dart';
import '../domain/task_repository.dart';
import 'task_model.dart';
import 'task_remote_datasource.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl(this._remote);
  final TaskRemoteDataSource _remote;

  @override
  Stream<List<Task>> watchTasks(String userId) =>
      _remote.watchTasks(userId).map((list) {
        final tasks = List<Task>.of(list);
        tasks.sort((a, b) {
          final byDate = a.dueDate.compareTo(b.dueDate); // earliest first
          return byDate != 0 ? byDate : a.title.compareTo(b.title);
        });
        return tasks;
      }).handleError((Object e) {
        throw _wrap(e);
      });

  @override
  Future<void> addTask(String userId, Task task) =>
      _guard(() => _remote.add(userId, TaskModel.fromEntity(task)));

  @override
  Future<void> updateTask(String userId, Task task) =>
      _guard(() => _remote.upsert(userId, TaskModel.fromEntity(task)));

  @override
  Future<void> deleteTask(String userId, String taskId) =>
      _guard(() => _remote.delete(userId, taskId));

  @override
  Future<void> setCompleted(String userId, String taskId, bool value) =>
      _guard(() => _remote.setCompleted(userId, taskId, value));

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      throw _wrap(e);
    }
  }

  AppException _wrap(Object e) {
    if (e is FirebaseException) {
      if (e.code == 'permission-denied') {
        return const AppException(
            'You do not have permission to do that. Check Firestore rules.');
      }
      if (e.code == 'unavailable') {
        return const AppException('You appear to be offline.');
      }
    }
    return const AppException('Could not complete the request.');
  }
}
