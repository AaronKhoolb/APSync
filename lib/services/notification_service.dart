import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/sync_result.dart';

class NotificationService {
  static const _channelId = 'apsync';
  static const _channelName = 'APSync';
  static const _channelDescription =
      'Notifications for timetable sync status and changes.';

  final _plugin = FlutterLocalNotificationsPlugin();

  /// Called when the user taps a notification. Set from main.dart so the
  /// router can navigate. The payload we set on each notification (currently
  /// always 'home') is passed back here.
  static void Function(String? payload)? onNotificationTap;

  Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      const InitializationSettings(android: android),
      onDidReceiveNotificationResponse: (response) {
        onNotificationTap?.call(response.payload);
      },
    );
  }

  Future<bool> requestPermissions() async {
    final granted = await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    return granted ?? false;
  }

  Future<void> showSyncResult(SyncResult result) async {
    if (result.status == SyncStatus.error) {
      await _show(
        id: 1,
        title: 'Sync failed',
        body: result.error ?? 'Unknown error',
      );
      return;
    }

    if (!result.hasChanges) return; // Silent when nothing changed

    await _show(
      id: 1,
      title: 'Timetable updated',
      body: _buildBody(result),
    );
  }

  String _buildBody(SyncResult r) {
    final parts = <String>[];
    if (r.added > 0) parts.add('${r.added} class${r.added > 1 ? 'es' : ''} added');
    if (r.updated > 0) parts.add('${r.updated} updated');
    if (r.removed > 0) parts.add('${r.removed} cancelled');
    return parts.join(' · ');
  }

  Future<void> _show({
    required int id,
    required String title,
    required String body,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );
    await _plugin.show(id, title, body, details, payload: 'home');
  }
}
