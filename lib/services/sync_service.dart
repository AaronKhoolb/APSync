import 'package:flutter/foundation.dart';
import '../models/sync_result.dart';
import '../utils/event_overrides.dart';
import '../utils/intake_matcher.dart';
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

      // Filter by user's intake (handles base/specialisation pairing) and
      // selected groupings.
      final filtered = entries.where((e) {
        if (!intakeMatches(e.intake, settings.intake)) return false;
        if (settings.selectedGroupings.isEmpty) return true;
        return settings.selectedGroupings.contains(e.grouping.toUpperCase());
      }).toList();

      // Apply user-saved overrides (e.g. lecturer-announced reschedules)
      // *after* filtering so an unrelated override never sneaks in.
      final withOverrides =
          applyOverrides(filtered, settings.eventOverrides);

      // Cache raw full timetable for future diff
      await storage.cacheTimetable(entries);

      final (:added, :updated, :removed) = await calendar.sync(
        settings.calendarId,
        withOverrides,
      );

      // Auto-delete past events if enabled
      if (settings.autoDeletePastEvents) {
        final cleaned = await calendar.deletePastEvents(settings.calendarId);
        if (cleaned > 0) {
          debugPrint('[APSync] Auto-cleaned $cleaned past events');
        }
      }

      await storage.saveLastSyncedAt(DateTime.now());

      // Refresh home-screen widget with today's classes.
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
