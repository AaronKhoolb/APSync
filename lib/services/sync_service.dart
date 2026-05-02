import '../models/sync_result.dart';
import '../utils/event_overrides.dart';

import 'api_service.dart';
import 'calendar_service.dart';
import 'notification_service.dart';
import 'storage_service.dart';
import 'widget_service.dart';

class SyncService {
  SyncService({
    required this.api,
    required this.calendar,
    required this.notification,
    required this.storage,
    required this.widget,
  });

  final ApiService api;
  final CalendarService calendar;
  final NotificationService notification;
  final StorageService storage;
  final WidgetService widget;

  Future<SyncResult> sync({bool silent = false}) async {
    final settings = storage.loadSettings();
    if (!settings.isOnboardingComplete) {
      return SyncResult.failure('Setup not complete');
    }

    try {
      final entries = await api.fetchTimetable();

      final filtered = entries.where(settings.matches).toList();

      final withOverrides =
          applyOverrides(filtered, settings.eventOverrides);

      await storage.cacheTimetable(entries);

      final (:added, :updated, :removed) = await calendar.sync(
        settings.calendarId,
        withOverrides,
        reminderMinutes: settings.reminderMinutes,
      );

      if (settings.autoDeletePastEvents) {
        await calendar.deletePastEvents(settings.calendarId);
      }

      await storage.saveLastSyncedAt(DateTime.now());

      await widget.pushTodaySummary(withOverrides);

      final result = SyncResult.success(
        added: added,
        updated: updated,
        removed: removed,
      );

      if (!silent && settings.notificationsEnabled) {
        await notification.showSyncResult(result);
      }

      return result;
    } catch (e) {
      final result = SyncResult.failure(e.toString());
      if (!silent && settings.notificationsEnabled) {
        await notification.showSyncResult(result);
      }
      return result;
    }
  }
}
