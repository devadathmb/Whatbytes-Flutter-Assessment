import 'task.dart';
import 'task_repository.dart';

class WatchTasks {
  WatchTasks(this._repo);
  final TaskRepository _repo;
  Stream<List<Task>> call(String uid) => _repo.watchTasks(uid);
}

class AddTask {
  AddTask(this._repo);
  final TaskRepository _repo;
  Future<void> call(String uid, Task task) => _repo.addTask(uid, task);
}

class UpdateTask {
  UpdateTask(this._repo);
  final TaskRepository _repo;
  Future<void> call(String uid, Task task) => _repo.updateTask(uid, task);
}

class DeleteTask {
  DeleteTask(this._repo);
  final TaskRepository _repo;
  Future<void> call(String uid, String id) => _repo.deleteTask(uid, id);
}

class SetTaskCompleted {
  SetTaskCompleted(this._repo);
  final TaskRepository _repo;
  Future<void> call(String uid, String id, bool value) =>
      _repo.setCompleted(uid, id, value);
}
