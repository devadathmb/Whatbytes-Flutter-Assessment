import 'package:flutter/material.dart';

import '../domain/task.dart';

extension PriorityStyle on Priority {
  Color get color => switch (this) {
        Priority.low => const Color(0xFF38BDF8), // sky blue
        Priority.medium => const Color(0xFFF59E0B), // amber
        Priority.high => const Color(0xFFEF4444), // red
      };
}