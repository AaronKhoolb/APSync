import 'package:permission_handler/permission_handler.dart';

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

  bool get canContinue => calendarGranted;

  bool get anyBlocked => calendarBlocked || notificationBlocked;
}

class PermissionService {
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
