import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/theme_provider.dart';

class ThemeModeButton extends ConsumerWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    const items = {
      ThemeMode.system: (Icons.brightness_auto_outlined, 'System default'),
      ThemeMode.light: (Icons.light_mode_outlined, 'Light'),
      ThemeMode.dark: (Icons.dark_mode_outlined, 'Dark'),
    };
    return PopupMenuButton<ThemeMode>(
      tooltip: 'Theme',
      icon: Icon(items[mode]!.$1),
      initialValue: mode,
      onSelected: ref.read(themeModeProvider.notifier).set,
      itemBuilder: (_) => [
        for (final e in items.entries)
          PopupMenuItem(
            value: e.key,
            child: Row(children: [
              Icon(e.value.$1, size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(e.value.$2)),
              if (e.key == mode) const Icon(Icons.check, size: 18),
            ]),
          ),
      ],
    );
  }
}