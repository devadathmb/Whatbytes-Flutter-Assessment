import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/notification_service.dart';
import '../../auth/presentation/auth_providers.dart';
import 'task_providers.dart';

/// Keeps scheduled reminders in step with the live task list.
/// Watch this once from the task list page.
final notificationSyncProvider = Provider<void>((ref) {
  final service = NotificationService.instance;

  ref.listen(tasksStreamProvider, (_, next) {
    final list = next.asData?.value;
    if (list == null) return;
    service.ensurePermissions();
    service.sync(list);
  }, fireImmediately: true);

  // Don't leave reminders behind for a signed-out account.
  ref.listen(currentUserProvider, (prev, next) {
    if (next == null) service.cancelAll();
  });
});