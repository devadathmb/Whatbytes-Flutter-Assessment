import 'package:cloud_firestore/cloud_firestore.dart';

import 'task_model.dart';

/// Firestore layout: users/{uid}/tasks/{taskId}
class TaskRemoteDataSource {
  TaskRemoteDataSource(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('users').doc(uid).collection('tasks');

  Stream<List<TaskModel>> watchTasks(String uid) => _col(uid)
      .snapshots()
      .map((snap) => snap.docs.map(TaskModel.fromDoc).toList());

  Future<void> add(String uid, TaskModel task) async {
    await _col(uid).add(task.toMap());
  }

  Future<void> upsert(String uid, TaskModel task) =>
      _col(uid).doc(task.id).set(task.toMap());

  Future<void> delete(String uid, String id) => _col(uid).doc(id).delete();

  Future<void> setCompleted(String uid, String id, bool value) =>
      _col(uid).doc(id).update({'isCompleted': value});
}
