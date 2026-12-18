import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/tasks/domain/task.dart';
import '../../features/tasks/presentation/priority_style.dart';
import '../../features/tasks/presentation/task_providers.dart';

class FilterBar extends ConsumerWidget {
  const FilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(taskFilterProvider);
    final asc = ref.watch(sortOrderProvider) == SortOrder.asc;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 4),
      child: Row(
        children: [
          ActionChip(
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            tooltip: asc ? 'Earliest first' : 'Latest first',
            avatar: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                asc ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                key: ValueKey(asc),
                size: 16,
              ),
            ),
            label: const Text('Due'),
            onPressed: ref.read(sortOrderProvider.notifier).toggle,
          ),
          const SizedBox(width: 14),
          for (final p in Priority.values) ...[
            _PriorityPill(
              priority: p,
              selected: filter.priorities.contains(p),
              onTap: () =>
                  ref.read(taskFilterProvider.notifier).togglePriority(p),
            ),
            const SizedBox(width: 8),
          ],
          const Spacer(),
          IconButton(
            tooltip: 'Clear filters',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.filter_alt_off_outlined),
            onPressed: filter.isActive
                ? ref.read(taskFilterProvider.notifier).clear
                : null,
          ),
        ],
      ),
    );
  }
}

class _PriorityPill extends StatelessWidget {
  const _PriorityPill({
    required this.priority,
    required this.selected,
    required this.onTap,
  });
  final Priority priority;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = priority.color;
    final onColor = ThemeData.estimateBrightnessForColor(c) == Brightness.dark
        ? Colors.white
        : Colors.black87;

    return Tooltip(
      message: priority.label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 40,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c : c.withAlpha(35),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: c, width: 1.5),
          ),
          child: Text(
            priority.label[0].toUpperCase(),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: selected ? onColor : c,
            ),
          ),
        ),
      ),
    );
  }
}