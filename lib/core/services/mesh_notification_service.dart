import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/sos_message.dart';

class MeshNotificationService {
  static const String defaultAndroidSmallIcon = '@drawable/ic_notification';
  static const String alertChannelId = 'offline_sos_alerts';
  static const String alertChannelName = 'Emergency Alerts';
  static const String alertChannelDescription =
      'High-priority offline SOS and emergency alerts';
  static const String messageChannelId = 'offline_sos_messages';
  static const String messageChannelName = 'Mesh Messages';
  static const String messageChannelDescription =
      'Standard offline mesh messages';

  final FlutterLocalNotificationsPlugin _plugin;
  final String smallIcon;

  MeshNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    this.smallIcon = defaultAndroidSmallIcon,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    try {
      final androidInit = AndroidInitializationSettings(smallIcon);
      final initSettings = InitializationSettings(android: androidInit);
      await _plugin.initialize(settings: initSettings);
    } catch (_) {}
  }

  Future<void> showForIncomingMessage({
    required SosMessage message,
    required String notifMode,
  }) async {
    if (notifMode == 'off') return;
    final isAlert = message.isAlertItem;
    if (notifMode == 'alerts' && !isAlert) return;
    if (notifMode == 'messages' && isAlert) return;

    final androidDetails = AndroidNotificationDetails(
      isAlert ? alertChannelId : messageChannelId,
      isAlert ? alertChannelName : messageChannelName,
      channelDescription: isAlert
          ? alertChannelDescription
          : messageChannelDescription,
      importance: isAlert ? Importance.max : Importance.defaultImportance,
      priority: isAlert ? Priority.high : Priority.defaultPriority,
    );

    await _plugin.show(
      id: message.messageId.hashCode,
      title: '${message.category} • ${message.senderNode}',
      body: message.text,
      notificationDetails: NotificationDetails(android: androidDetails),
    );
  }
}
