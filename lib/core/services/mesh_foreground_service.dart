import 'package:flutter_foreground_task/flutter_foreground_task.dart';

class MeshForegroundService {
  static const String defaultChannelId = 'offline_sos_mesh_service';
  static const String defaultChannelName = 'Offline SOS Mesh Connection';
  static const String defaultChannelDescription =
      'Keeps Offline SOS mesh active in the background';
  static const String defaultNotificationTitle = 'Offline SOS';
  static const String defaultActiveStatusText =
      'Mesh active • Running in background';

  final String channelId;
  final String channelName;
  final String channelDescription;

  const MeshForegroundService({
    this.channelId = defaultChannelId,
    this.channelName = defaultChannelName,
    this.channelDescription = defaultChannelDescription,
  });

  Future<void> syncService({
    required bool enabled,
    String title = defaultNotificationTitle,
    String statusText = defaultActiveStatusText,
  }) async {
    try {
      if (!enabled) {
        await FlutterForegroundTask.stopService();
        return;
      }

      final perm = await FlutterForegroundTask.checkNotificationPermission();
      if (perm != NotificationPermission.granted) {
        await FlutterForegroundTask.requestNotificationPermission();
      }

      FlutterForegroundTask.init(
        androidNotificationOptions: AndroidNotificationOptions(
          channelId: channelId,
          channelName: channelName,
          channelDescription: channelDescription,
          channelImportance: NotificationChannelImportance.LOW,
          priority: NotificationPriority.LOW,
          onlyAlertOnce: true,
        ),
        iosNotificationOptions: const IOSNotificationOptions(
          showNotification: false,
          playSound: false,
        ),
        foregroundTaskOptions: ForegroundTaskOptions(
          eventAction: ForegroundTaskEventAction.nothing(),
          autoRunOnBoot: false,
          allowWakeLock: true,
          allowWifiLock: true,
        ),
      );

      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.updateService(
          notificationTitle: title,
          notificationText: statusText,
        );
      } else {
        await FlutterForegroundTask.startService(
          notificationTitle: title,
          notificationText: statusText,
        );
      }
    } catch (_) {}
  }
}
