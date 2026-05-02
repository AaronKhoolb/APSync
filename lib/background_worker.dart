import 'package:flutter/foundation.dart';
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

Future<void> registerBackgroundSync() async {
  if (kIsWeb) return;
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
  if (kIsWeb) return;
  await Workmanager().cancelByTag(_taskTag);
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    if (taskName != _taskName) return true;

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
