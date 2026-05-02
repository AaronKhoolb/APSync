import 'package:timezone/data/latest.dart' as tz;
import 'package:workmanager/workmanager.dart';

import 'services/api_service.dart';
import 'services/calendar_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'services/sync_service.dart';
import 'services/widget_service.dart';

const _taskName = 'apsync_daily';
const _taskTag = 'apsync';

/// Register the background task. Call this once after onboarding completes.
Future<void> registerBackgroundSync() async {
  await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
  await Workmanager().registerPeriodicTask(
    _taskTag,
    _taskName,
    frequency: const Duration(hours: 12),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingWorkPolicy.keep,
  );
}

Future<void> cancelBackgroundSync() async {
  await Workmanager().cancelByTag(_taskTag);
}

/// Top-level callback — must be a bare function (not a method or closure).
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    if (taskName != _taskName) return true;

    // Reconstruct services from scratch (background isolate has no app state).
    // Timezone DB must be re-initialised here — CalendarService pins events to
    // Asia/Kuala_Lumpur and getLocation() will throw without it.
    tz.initializeTimeZones();

    final storage = StorageService();
    await storage.init();

    final settings = storage.loadSettings();
    if (!settings.isOnboardingComplete) return true;
    if (!settings.backgroundSyncEnabled) return true;

    final notification = NotificationService();
    await notification.init();

    final sync = SyncService(
      api: ApiService(),
      calendar: CalendarService(),
      notification: notification,
      storage: storage,
      widget: WidgetService(),
    );

    await sync.sync();
    return true;
  });
}
