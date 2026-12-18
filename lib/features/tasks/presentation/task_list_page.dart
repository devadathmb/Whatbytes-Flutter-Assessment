import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failures.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dialogs.dart';
import '../../../core/utils/ui.dart';
import '../../../core/widgets/theme_mode_button.dart';
import '../../auth/presentation/auth_providers.dart';
import 'notification_sync.dart';
import 'task_form_page.dart';
import 'task_providers.dart';
import '../../../core/widgets/filter_bar.dart';
import '../../../core/widgets/task_card.dart';

enum _MenuAction { deleteCompleted }

class TaskListPage extends ConsumerWidget {
  const TaskListPage({super.key});

  Future<void> _deleteCompleted(BuildContext context, WidgetRef ref) async {
    final done = (ref.read(tasksStreamProvider).asData?.value ?? [])
        .where((t) => t.isCompleted)
        .toList();
    if (done.isEmpty) return;

    final plural = done.length == 1 ? '' : 's';
    final ok = await confirmDelete(
      context,
      title: 'Delete ${done.length} completed task$plural?',
      message:
          'This removes all completed tasks permanently and cannot be undone.',
      confirmLabel: 'Delete all',
    );
    if (!ok || !context.mounted) return;

    ref.read(taskControllerProvider.notifier).deleteMany(done.map((t) => t.id));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${done.length} completed task$plural deleted'),
      ));
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(90, 40)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sign out')),
        ],
      ),
    );
    if (ok == true) {
      ref.read(taskFilterProvider.notifier).clear();
      await ref.read(authControllerProvider.notifier).signOut();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps the 1-hour / 10-minute reminders in sync with the task list.
    ref.watch(notificationSyncProvider);

    ref.listen(taskControllerProvider, (_, next) {
      if (next.hasError) showError(context, next.error!);
    });

    final email = ref.watch(currentUserProvider)?.email;
    final counts = ref.watch(taskCountsProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('My Tasks',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              if (email != null)
                Text(email,
                    style: TextStyle(
                        fontSize: 12, color: context.scheme.onSurfaceVariant)),
            ],
          ),
          actions: [
            const ThemeModeButton(),
            PopupMenuButton<_MenuAction>(
              tooltip: 'More',
              onSelected: (a) {
                if (a == _MenuAction.deleteCompleted) {
                  _deleteCompleted(context, ref);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _MenuAction.deleteCompleted,
                  enabled: counts.completed > 0,
                  child: Row(children: [
                    const Icon(Icons.delete_sweep_outlined, size: 20),
                    const SizedBox(width: 12),
                    Text('Delete completed (${counts.completed})'),
                  ]),
                ),
              ],
            ),
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () => _signOut(context, ref),
            ),
          ],
          bottom: TabBar(
            dividerColor: Colors.transparent,
            indicatorSize: TabBarIndicatorSize.label,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            tabs: [
              _CountTab('All', counts.all),
              _CountTab('Pending', counts.pending),
              _CountTab('Completed', counts.completed),
            ],
          ),
        ),
        body: Column(
          children: [
            const FilterBar(),
            const Expanded(
              child: TabBarView(
                children: [
                  _TaskTab(status: StatusFilter.all),
                  _TaskTab(status: StatusFilter.pending),
                  _TaskTab(status: StatusFilter.completed),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TaskFormPage()),
          ),
          icon: const Icon(Icons.add_rounded),
          label: const Text('New task'),
        ),
      ),
    );
  }
}

class _CountTab extends StatelessWidget {
  const _CountTab(this.label, this.count);
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
              color: scheme.primary.withAlpha(35),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count',
                style: TextStyle(fontSize: 11, color: scheme.primary)),
          ),
        ],
      ),
    );
  }
}

class _TaskTab extends ConsumerWidget {
  const _TaskTab({required this.status});
  final StatusFilter status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksForTabProvider(status));
    final filtered = ref.watch(taskFilterProvider).isActive;

    return tasks.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(messageOf(e))),
      data: (list) {
        if (list.isEmpty) {
          return _EmptyState(status: status, filtered: filtered);
        }
        return ListView.builder(
          padding: const EdgeInsets.only(top: 4, bottom: 96),
          itemCount: list.length,
          itemBuilder: (_, i) =>
              TaskCard(key: ValueKey(list[i].id), task: list[i]),
        );
      },
    );
  }
}

class _EmptyState extends ConsumerWidget {
  const _EmptyState({required this.status, required this.filtered});
  final StatusFilter status;
  final bool filtered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.scheme;
    final (icon, title, hint) = filtered
        ? (
            Icons.filter_alt_off_outlined,
            'No tasks match these filters',
            'Try changing or clearing the filters.'
          )
        : switch (status) {
            StatusFilter.all => (
                Icons.inbox_outlined,
                'No tasks yet',
                'Tap "New task" to add your first one.'
              ),
            StatusFilter.pending => (
                Icons.celebration_outlined,
                'Nothing pending',
                'You are all caught up.'
              ),
            StatusFilter.completed => (
                Icons.task_alt_rounded,
                'Nothing completed yet',
                'Finished tasks will show up here.'
              ),
          };

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: scheme.primary.withAlpha(120)),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(hint, style: TextStyle(color: scheme.onSurfaceVariant)),
            if (filtered) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => ref.read(taskFilterProvider.notifier).clear(),
                child: const Text('Clear filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}