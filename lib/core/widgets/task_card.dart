import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../features/tasks/domain/task.dart';
import '../../features/tasks/presentation/priority_style.dart';
import '../../features/tasks/presentation/task_form_page.dart';
import '../../features/tasks/presentation/task_providers.dart';
class TaskCard extends ConsumerWidget {
  const TaskCard({super.key, required this.task});
  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.scheme;
    final dark = context.isDark;
    final pColor = task.priority.color;
    final doneColor = dark ? const Color(0xFF166534) : const Color(0xFFBBF7D0);
    final radius = BorderRadius.circular(16);

    final overdue = !task.isCompleted && task.dueDate.isBefore(DateTime.now());

    final titleStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          decoration: task.isCompleted ? TextDecoration.lineThrough : null,
          color: task.isCompleted
              ? scheme.onSurface.withAlpha(150)
              : scheme.onSurface,
        );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: context.cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => TaskFormPage(task: task)),
          ),
          child: Stack(
            children: [
              // Priority gradient rising from the bottom edge.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        pColor.withAlpha(dark ? 120 : 100),
                        pColor.withAlpha(0),
                      ],
                      stops: const [0, 0.9],
                    ),
                  ),
                ),
              ),
              // Green completion fill: animates in on check, out on uncheck.
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: task.isCompleted ? 1.0 : 0.0),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: v,
                      heightFactor: 1,
                      child: ColoredBox(color: doneColor),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                child: Row(
                  children: [
                    Checkbox(
                      value: task.isCompleted,
                      shape: const CircleBorder(),
                      activeColor: const Color(0xFF16A34A),
                      side: BorderSide(color: pColor, width: 2),
                      onChanged: (_) => ref
                          .read(taskControllerProvider.notifier)
                          .toggle(task),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(task.title, style: titleStyle),
                            if (task.description.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                task.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    TextStyle(color: scheme.onSurfaceVariant),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(mainAxisSize: MainAxisSize.min, children: [
                                  CircleAvatar(
                                      radius: 5, backgroundColor: pColor),
                                  const SizedBox(width: 6),
                                  Text(task.priority.label,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12)),
                                ]),
                                Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(
                                    overdue
                                        ? Icons.warning_amber_rounded
                                        : Icons.calendar_today_outlined,
                                    size: 14,
                                    color: overdue
                                        ? scheme.error
                                        : scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    DateFormat('EEE, d MMM · h:mm a')
                                        .format(task.dueDate),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: overdue
                                          ? scheme.error
                                          : scheme.onSurfaceVariant,
                                      fontWeight: overdue
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ]),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline_rounded),
                      color: scheme.onSurfaceVariant,
                      onPressed: () {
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
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}