import 'package:device_calendar/device_calendar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/event_override.dart';
import '../models/sync_result.dart';
import '../models/timetable_entry.dart';
import '../models/user_settings.dart';
import '../services/api_service.dart';
import '../services/calendar_service.dart';
import '../services/notification_service.dart';
import '../services/permission_service.dart';
import '../services/storage_service.dart';
import '../services/sync_service.dart';
import '../services/widget_service.dart';
import '../utils/event_overrides.dart';
import '../utils/intake_matcher.dart';


final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError('storageService must be overridden in ProviderScope');
});

final apiServiceProvider = Provider<ApiService>((ref) {
  final settings = ref.watch(settingsProvider);
  return ApiService(apiUrl: settings.apiUrl);
});

final calendarServiceProvider =
    Provider<CalendarService>((ref) => CalendarService());

final notificationServiceProvider =
    Provider<NotificationService>((ref) => NotificationService());

final permissionServiceProvider =
    Provider<PermissionService>((ref) => PermissionService());

final widgetServiceProvider =
    Provider<WidgetService>((ref) => WidgetService());

final syncServiceProvider = Provider<SyncService>((ref) => SyncService(
      api: ref.watch(apiServiceProvider),
      calendar: ref.watch(calendarServiceProvider),
      notification: ref.watch(notificationServiceProvider),
      storage: ref.watch(storageServiceProvider),
      widget: ref.watch(widgetServiceProvider),
    ));


class SettingsNotifier extends Notifier<UserSettings> {
  @override
  UserSettings build() => ref.watch(storageServiceProvider).loadSettings();

  Future<void> update(UserSettings settings) async {
    await ref.read(storageServiceProvider).saveSettings(settings);
    state = settings;
  }

  Future<void> markSynced() async {
    final now = DateTime.now();
    await ref.read(storageServiceProvider).saveLastSyncedAt(now);
    state = state.copyWith(lastSyncedAt: now);
  }

  /// Save (or clear) an override for a single class instance, keyed by the
  /// original [TimetableEntry.calendarEventId]. Pass null to clear.
  Future<void> setEventOverride(String key, EventOverride? override) async {
    final next = Map<String, EventOverride>.from(state.eventOverrides);
    if (override == null || override.isEmpty) {
      next.remove(key);
    } else {
      next[key] = override;
    }
    await update(state.copyWith(eventOverrides: next));
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, UserSettings>(
  SettingsNotifier.new,
);


final timetableFetchProvider =
    FutureProvider.autoDispose<List<TimetableEntry>>((ref) async {
  return ref.watch(apiServiceProvider).fetchTimetable();
});


final intakeListProvider = Provider.autoDispose<AsyncValue<List<String>>>((ref) {
  return ref.watch(timetableFetchProvider).whenData(
        (entries) => entries.map((e) => e.intake).toSet().toList()..sort(),
      );
});


final groupingsForIntakeProvider =
    Provider.autoDispose.family<AsyncValue<List<String>>, String>((ref, intake) {
  return ref.watch(timetableFetchProvider).whenData(
        (entries) => entries
            // Use intakeMatches so a specialisation student also sees
            // groupings on the shared base intake.
            .where((e) => intakeMatches(e.intake, intake))
            .map((e) => e.grouping.toUpperCase())
            .where((g) => g.isNotEmpty)
            .toSet()
            .toList()
          ..sort(),
      );
});


final userTimetableProvider =
    Provider.autoDispose<AsyncValue<List<TimetableEntry>>>((ref) {
  final settings = ref.watch(settingsProvider);
  final storage = ref.watch(storageServiceProvider);

  return ref.watch(timetableFetchProvider).whenData(
        (liveEntries) {
          // Merge live + cached for full history.
          // Key includes intake + grouping to avoid collisions:
          // same class is listed under multiple intake variants AND groupings.
          final cached = storage.loadCachedTimetable() ?? [];
          final map = <String, TimetableEntry>{};
          for (final e in cached) {
            map['${e.intake}|${e.grouping}|${e.calendarEventId}'] = e;
          }
          for (final e in liveEntries) {
            map['${e.intake}|${e.grouping}|${e.calendarEventId}'] = e;
          }

          final filtered = map.values
              .where((e) {
                if (!intakeMatches(e.intake, settings.intake)) return false;
                if (settings.selectedGroupings.isEmpty) return true;
                return settings.selectedGroupings
                    .contains(e.grouping.toUpperCase());
              })
              .toList();

          // Apply user overrides so the home screen shows the rescheduled
          // time/room rather than the API's original.
          return applyOverrides(filtered, settings.eventOverrides)
            ..sort((a, b) => a.startTime.compareTo(b.startTime));
        },
      );
});


final writableCalendarsProvider =
    FutureProvider.autoDispose<List<Calendar>>((ref) async {
  return ref.watch(calendarServiceProvider).getWritableCalendars();
});


class SyncNotifier extends Notifier<SyncResult> {
  @override
  SyncResult build() => const SyncResult.idle();

  Future<void> run() async {
    if (state.status == SyncStatus.syncing) return;
    state = const SyncResult.syncing();
    final result = await ref.read(syncServiceProvider).sync();
    state = result;
    if (result.status == SyncStatus.success) {
      ref.read(settingsProvider.notifier).markSynced();
      // Invalidate so the UI reflects latest data
      ref.invalidate(timetableFetchProvider);
    }
  }
}

final syncProvider = NotifierProvider<SyncNotifier, SyncResult>(
  SyncNotifier.new,
);
