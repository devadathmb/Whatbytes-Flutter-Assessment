import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failures.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/task_remote_datasource.dart';
import '../data/task_repository_impl.dart';
import '../domain/task.dart';
import '../domain/task_repository.dart';
import '../domain/task_usecases.dart';

// ---------- wiring ----------
final firestoreProvider =
    Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => TaskRepositoryImpl(
    TaskRemoteDataSource(ref.watch(firestoreProvider)),
  ),
);

final watchTasksUseCaseProvider =
    Provider((ref) => WatchTasks(ref.watch(taskRepositoryProvider)));
final addTaskUseCaseProvider =
    Provider((ref) => AddTask(ref.watch(taskRepositoryProvider)));
final updateTaskUseCaseProvider =
    Provider((ref) => UpdateTask(ref.watch(taskRepositoryProvider)));
final deleteTaskUseCaseProvider =
    Provider((ref) => DeleteTask(ref.watch(taskRepositoryProvider)));
final setCompletedUseCaseProvider =
    Provider((ref) => SetTaskCompleted(ref.watch(taskRepositoryProvider)));

// ---------- data ----------
final tasksStreamProvider = StreamProvider<List<Task>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream<List<Task>>.empty();
  return ref.watch(watchTasksUseCaseProvider)(user.uid);
});

// ---------- filtering & sorting ----------
enum StatusFilter { all, pending, completed }

enum SortOrder { asc, desc }

class TaskFilter extends Equatable {
  const TaskFilter({this.priorities = const {}});
  final Set<Priority> priorities; // empty = all priorities

  bool get isActive => priorities.isNotEmpty;

  @override
  List<Object?> get props => [priorities];
}

class TaskFilterNotifier extends Notifier<TaskFilter> {
  @override
  TaskFilter build() => const TaskFilter();

  void togglePriority(Priority p) {
    final next = {...state.priorities};
    if (!next.remove(p)) next.add(p);
    state = TaskFilter(priorities: next);
  }

  void clear() => state = const TaskFilter();
}

final taskFilterProvider =
    NotifierProvider<TaskFilterNotifier, TaskFilter>(TaskFilterNotifier.new);

class SortOrderNotifier extends Notifier<SortOrder> {
  @override
  SortOrder build() => SortOrder.asc;

  void toggle() =>
      state = state == SortOrder.asc ? SortOrder.desc : SortOrder.asc;
}

final sortOrderProvider =
    NotifierProvider<SortOrderNotifier, SortOrder>(SortOrderNotifier.new);

/// Tasks for one tab, after priority filter + due date/time sort.
final tasksForTabProvider =
    Provider.family<AsyncValue<List<Task>>, StatusFilter>((ref, status) {
  final tasks = ref.watch(tasksStreamProvider);
  final f = ref.watch(taskFilterProvider);
  final order = ref.watch(sortOrderProvider);

  return tasks.whenData((list) {
    final out = list.where((t) {
      final okPriority =
          f.priorities.isEmpty || f.priorities.contains(t.priority);
      final okStatus = switch (status) {
        StatusFilter.all => true,
        StatusFilter.pending => !t.isCompleted,
        StatusFilter.completed => t.isCompleted,
      };
      return okPriority && okStatus;
    }).toList();

    out.sort((a, b) {
      final c = a.dueDate.compareTo(b.dueDate);
      final byDate = order == SortOrder.asc ? c : -c;
      return byDate != 0
          ? byDate
          : a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return out;
  });
});

/// Unfiltered counts for the tab badges and the "delete completed" action.
final taskCountsProvider =
    Provider<({int all, int pending, int completed})>((ref) {
  final list = ref.watch(tasksStreamProvider).asData?.value ?? const <Task>[];
  final done = list.where((t) => t.isCompleted).length;
  return (all: list.length, pending: list.length - done, completed: done);
});

// ---------- mutations ----------
class TaskController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  String _uid() {
    final user = ref.read(currentUserProvider);
    if (user == null) throw const AppException('Please sign in again.');
    return user.uid;
  }

  Future<void> save(Task task) => _run(
        () => task.id.isEmpty
            ? ref.read(addTaskUseCaseProvider)(_uid(), task)
            : ref.read(updateTaskUseCaseProvider)(_uid(), task),
      );

  Future<void> delete(String id) =>
      _run(() => ref.read(deleteTaskUseCaseProvider)(_uid(), id));

  Future<void> deleteMany(Iterable<String> ids) => _run(() async {
        final uid = _uid();
        final del = ref.read(deleteTaskUseCaseProvider);
        await Future.wait(ids.map((id) => del(uid, id)));
      });

  Future<void> toggle(Task task) => _run(
        () => ref.read(setCompletedUseCaseProvider)(
            _uid(), task.id, !task.isCompleted),
      );

  /// Re-creates a deleted task.
  Future<void> restore(Task task) =>
      _run(() => ref.read(updateTaskUseCaseProvider)(_uid(), task));

  Future<void> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(action);
  }
}

final taskControllerProvider =
    AsyncNotifierProvider<TaskController, void>(TaskController.new);