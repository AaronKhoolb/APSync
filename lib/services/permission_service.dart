import 'package:permission_handler/permission_handler.dart';

/// Boolean snapshot the UI uses to render the permissions screen and the
/// settings page. We deliberately compare PermissionStatus values directly
/// (`== PermissionStatus.granted`) instead of using the `.isGranted`
/// extension getter — extensions are resolved statically and have bitten us
/// once already when the call site lost the import.
class PermissionStatuses {
  const PermissionStatuses({
    required this.calendar,
    required this.notification,
  });

  final PermissionStatus calendar;
  final PermissionStatus notification;

  bool get calendarGranted =>
      calendar == PermissionStatus.granted ||
      calendar == PermissionStatus.limited;

  bool get notificationGranted =>
      notification == PermissionStatus.granted ||
      notification == PermissionStatus.limited;

  bool get calendarBlocked =>
      calendar == PermissionStatus.permanentlyDenied;

  bool get notificationBlocked =>
      notification == PermissionStatus.permanentlyDenied;

  /// Onboarding gate: notifications are nice-to-have; calendar is required.
  bool get canContinue => calendarGranted;

  bool get anyBlocked => calendarBlocked || notificationBlocked;
}

class PermissionService {
  /// Request both permissions in a single OS prompt batch. Android shows
  /// them sequentially but the user only invokes the flow once, so it feels
  /// like one ask.
  Future<PermissionStatuses> requestAll() async {
    await [
      Permission.calendarFullAccess,
      Permission.notification,
    ].request();
    return check();
  }

  Future<PermissionStatuses> check() async {
    return PermissionStatuses(
      calendar: await Permission.calendarFullAccess.status,
      notification: await Permission.notification.status,
    );
  }

  Future<void> openSettings() async {
    await openAppSettings();
  }
}
