import 'package:flutter/material.dart';

import '../../features/tasks/domain/task.dart';

Color priorityColor(Priority p) => switch (p) {
      Priority.low => const Color(0xFF16A34A),
      Priority.medium => const Color(0xFFF59E0B),
      Priority.high => const Color(0xFFDC2626),
    };

class PriorityChip extends StatelessWidget {
  const PriorityChip({super.key, required this.priority});
  final Priority priority;

  @override
  Widget build(BuildContext context) {
    final color = priorityColor(priority);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag_rounded, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            priority.label,
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
