import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterForegroundTask.initCommunicationPort();
  runApp(const OfflineSosApp());
}

class OfflineSosApp extends StatelessWidget {
  const OfflineSosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Offline SOS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF06080E),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF2D20),
          brightness: Brightness.dark,
          surface: const Color(0xFF0E131F),
        ),
        cardTheme: const CardThemeData(color: Color(0xFF0E131F), elevation: 0),
        useMaterial3: true,
      ),
      home: const MeshHomeScreen(),
    );
  }
}

class _CustomTagEntry {
  final String name;
  final String value;
  final bool sendAsAlert;

  const _CustomTagEntry({
    required this.name,
    required this.value,
    this.sendAsAlert = false,
  });

  _CustomTagEntry copyWith({bool? sendAsAlert, String? value}) {
    return _CustomTagEntry(
      name: name,
      value: value ?? this.value,
      sendAsAlert: sendAsAlert ?? this.sendAsAlert,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'value': value,
    'sendAsAlert': sendAsAlert,
  };

  factory _CustomTagEntry.fromJson(Map<String, dynamic> json) =>
      _CustomTagEntry(
        name: json['name']?.toString() ?? '',
        value: json['value']?.toString() ?? '',
        sendAsAlert: json['sendAsAlert'] == true,
      );
}

class _ExtraDetailEntry {
  final String label;
  final String value;

  const _ExtraDetailEntry({required this.label, required this.value});

  Map<String, dynamic> toJson() => {'label': label, 'value': value};

  factory _ExtraDetailEntry.fromJson(Map<String, dynamic> json) =>
      _ExtraDetailEntry(
        label: json['label']?.toString() ?? '',
        value: json['value']?.toString() ?? '',
      );
}

class _TagItem {
  final String name;
  final String subtitle;
  final String? defaultValue;
  final IconData icon;
  final Color color;
  final bool isFixed;
  final bool isCustom;
  final bool isMedical;
  final bool isLocation;
  final bool sendAsAlert;

  const _TagItem({
    required this.name,
    required this.subtitle,
    this.defaultValue,
    required this.icon,
    required this.color,
    this.isFixed = false,
    this.isCustom = false,
    this.isMedical = false,
    this.isLocation = false,
    this.sendAsAlert = false,
  });
}

class SosMessage {
  final String messageId;
  final String senderNode;
  final String senderRole;
  final String? targetNode;
  final bool isDirect;
  final String category;
  final bool routeAsAlert;
  final String text;
  final bool includesLocation;
  final double? lat;
  final double? lng;
  final int hopCount;
  final String timestamp;
  final String deliveryStatus;
  final String? sendDurationText;
  final bool isArchived;

  const SosMessage({
    required this.messageId,
    required this.senderNode,
    required this.senderRole,
    this.targetNode,
    required this.isDirect,
    required this.category,
    this.routeAsAlert = false,
    required this.text,
    required this.includesLocation,
    required this.lat,
    required this.lng,
    required this.hopCount,
    required this.timestamp,
    this.deliveryStatus = 'Received',
    this.sendDurationText,
    this.isArchived = false,
  });

  SosMessage copyWith({
    int? hopCount,
    String? deliveryStatus,
    String? sendDurationText,
    bool? isArchived,
    bool? routeAsAlert,
  }) {
    return SosMessage(
      messageId: messageId,
      senderNode: senderNode,
      senderRole: senderRole,
      targetNode: targetNode,
      isDirect: isDirect,
      category: category,
      routeAsAlert: routeAsAlert ?? this.routeAsAlert,
      text: text,
      includesLocation: includesLocation,
      lat: lat,
      lng: lng,
      hopCount: hopCount ?? this.hopCount,
      timestamp: timestamp,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      sendDurationText: sendDurationText ?? this.sendDurationText,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  DateTime get parsedTime => DateTime.tryParse(timestamp) ?? DateTime.now();

  String get dateKey {
    final dt = parsedTime.toLocal();
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  String get shortTimeLabel {
    final dt = parsedTime.toLocal();
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$min $period';
  }

  bool get isAlertItem {
    if (routeAsAlert) return true;
    final lower = category.trim().toLowerCase();
    return lower == 'sos' || lower == 'medical' || lower == 'trapped';
  }

  Map<String, dynamic> toJson() => {
    'messageId': messageId,
    'senderNode': senderNode,
    'senderRole': senderRole,
    'targetNode': targetNode,
    'isDirect': isDirect,
    'category': category,
    'routeAsAlert': routeAsAlert,
    'text': text,
    'includesLocation': includesLocation,
    'lat': lat,
    'lng': lng,
    'hopCount': hopCount,
    'timestamp': timestamp,
    'deliveryStatus': deliveryStatus,
    'sendDurationText': sendDurationText,
    'isArchived': isArchived,
  };

  factory SosMessage.fromJson(Map<String, dynamic> json) => SosMessage(
    messageId: json['messageId']?.toString() ?? '',
    senderNode: json['senderNode']?.toString() ?? 'Unknown',
    senderRole: json['senderRole']?.toString() ?? 'Owner',
    targetNode: json['targetNode']?.toString(),
    isDirect: json['isDirect'] == true,
    category: json['category']?.toString() ?? 'Chat',
    routeAsAlert: json['routeAsAlert'] == true,
    text: json['text']?.toString() ?? '',
    includesLocation: json['includesLocation'] == true,
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
    hopCount: (json['hopCount'] as num?)?.toInt() ?? 0,
    timestamp:
        json['timestamp']?.toString() ?? DateTime.now().toIso8601String(),
    deliveryStatus: json['deliveryStatus']?.toString() ?? 'Received',
    sendDurationText: json['sendDurationText']?.toString(),
    isArchived: json['isArchived'] == true,
  );

  Uint8List toBytes() => Uint8List.fromList(utf8.encode(jsonEncode(toJson())));

  static SosMessage? fromBytes(Uint8List bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is Map<String, dynamic>) {
        return SosMessage.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}

class MeshHomeScreen extends StatefulWidget {
  const MeshHomeScreen({super.key});

  @override
  State<MeshHomeScreen> createState() => _MeshHomeScreenState();
}

class _MeshHomeScreenState extends State<MeshHomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const String _serviceId = 'com.offlinesos.mesh.v1';
  static const Strategy _strategy = Strategy.P2P_CLUSTER;

  static const String _prefDeviceName = 'offline_sos_device_name_v20';
  static const String _prefPinCode = 'offline_sos_4digit_pin_v20';
  static const String _prefSecQuestion = 'offline_sos_sec_question_v20';
  static const String _prefSecAnswer = 'offline_sos_sec_answer_v20';
  static const String _prefCustomTagEntries =
      'offline_sos_custom_tag_entries_v20';
  static const String _prefTagAlertMap = 'offline_sos_tag_alert_map_v20';
  static const String _prefSlotTags = 'offline_sos_slot_tags_v20';
  static const String _prefExtraDetails = 'offline_sos_extra_details_v20';
  static const String _prefGuardianName =
      'offline_sos_single_guardian_name_v20';
  static const String _prefGuardianPhone =
      'offline_sos_single_guardian_phone_v20';
  static const String _prefMedName = 'offline_sos_med_name_v20';
  static const String _prefMedPhone = 'offline_sos_med_phone_v20';
  static const String _prefMedParentPhone = 'offline_sos_med_parent_phone_v20';
  static const String _prefMedAddress = 'offline_sos_med_address_v20';
  static const String _prefMedIdName = 'offline_sos_med_id_name_v20';
  static const String _prefMedIdNumber = 'offline_sos_med_id_number_v20';
  static const String _prefMessages = 'offline_sos_messages_v20';
  static const String _prefAutoDeleteDays = 'offline_sos_auto_delete_days_v20';
  static const String _prefNotifMode = 'offline_sos_notif_mode_v21';
  static const String _prefBackgroundMode = 'offline_sos_bg_mode_v21';
  static const String _prefDeletedIds = 'offline_sos_deleted_ids_v21';

  static const List<String> _securityQuestions = [
    'What is your favorite childhood nickname?',
    'What is your mother\'s first name?',
    'What is your favorite school teacher\'s name?',
  ];

  static const List<int> _autoDeleteOptions = [0, 1, 3, 7, 30];

  static const List<_TagItem> _defaultTags = [
    _TagItem(
      name: 'SOS',
      subtitle: 'Emergency',
      icon: Icons.sos_rounded,
      color: Color(0xFFFF3B30),
      isFixed: true,
      sendAsAlert: true,
    ),
    _TagItem(
      name: 'Location',
      subtitle: 'GPS Share',
      icon: Icons.location_on_rounded,
      color: Color(0xFF38BDF8),
      isFixed: true,
      isLocation: true,
      sendAsAlert: false,
    ),
    _TagItem(
      name: 'Medical',
      subtitle: 'Medical ID',
      icon: Icons.medical_services_rounded,
      color: Color(0xFFFF453A),
      isMedical: true,
      sendAsAlert: true,
    ),
    _TagItem(
      name: 'Trapped',
      subtitle: 'Alert',
      icon: Icons.warning_amber_rounded,
      color: Color(0xFFFF9F0A),
      sendAsAlert: true,
    ),
    _TagItem(
      name: 'Safe',
      subtitle: 'Status',
      icon: Icons.verified_user_rounded,
      color: Color(0xFF30D158),
      sendAsAlert: false,
    ),
    _TagItem(
      name: 'Chat',
      subtitle: 'Message',
      icon: Icons.chat_bubble_outline_rounded,
      color: Color(0xFF60A5FA),
      sendAsAlert: false,
    ),
    _TagItem(
      name: 'Food/Water',
      subtitle: 'Supplies',
      icon: Icons.water_drop_rounded,
      color: Color(0xFF34D399),
      sendAsAlert: false,
    ),
    _TagItem(
      name: 'Shelter',
      subtitle: 'Area',
      icon: Icons.home_work_rounded,
      color: Color(0xFFFBBF24),
      sendAsAlert: false,
    ),
  ];

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final String _fallbackNodeId = 'Node_${Random().nextInt(899) + 100}';
  final TextEditingController _deviceNameController = TextEditingController();
  final TextEditingController _customTagNameController =
      TextEditingController();
  final TextEditingController _customTagValueController =
      TextEditingController();
  final TextEditingController _medNameController = TextEditingController();
  final TextEditingController _medPhoneController = TextEditingController();
  final TextEditingController _medParentPhoneController =
      TextEditingController();
  final TextEditingController _medAddressController = TextEditingController();
  final TextEditingController _medIdNameController = TextEditingController();
  final TextEditingController _medIdNumberController = TextEditingController();
  final TextEditingController _extraLabelController = TextEditingController();
  final TextEditingController _extraValueController = TextEditingController();
  final TextEditingController _guardianNameController = TextEditingController();
  final TextEditingController _guardianPhoneController =
      TextEditingController();
  final TextEditingController _msgInputController = TextEditingController();

  late final AnimationController _reloadAnimController;
  late final AnimationController _liquidAnimController;

  String _deviceLabel = '';
  String? _pinCode;
  String _secQuestion = _securityQuestions.first;
  String _secAnswer = '';

  String _guardianName = '';
  String _guardianPhone = '';

  String _medName = '';
  String _medPhone = '';
  String _medParentPhone = '';
  String _medAddress = '';
  String _medIdName = '';
  String _medIdNumber = '';

  List<String> _editableHomeSlots = ['Medical', 'Trapped', 'Safe', 'Chat'];
  String _selectedTag = 'SOS';
  String? _selectedTargetPeerId;
  int _autoDeleteDays = 7;
  int _bottomTabIndex = 0;
  int _messagesSubTab = 1;

  // 'both', 'alerts', 'messages', 'off'
  String _notifMode = 'both';
  bool _backgroundModeEnabled = true;

  bool _ownerUnlocked = false;
  bool _techUnlocked = false;
  bool _technicalMode = false;
  bool _showOwnerEditor = false;
  bool _showGuardianEditor = false;
  bool _showArchiveRetentionPanel = false;
  bool _customNewTagAsAlert = false;

  bool _meshActive = false;
  bool _resettingMesh = false;
  String? _resetTimeLabel;
  bool _permissionsReady = false;
  bool _sending = false;
  String? _lastSendTimeLabel;
  int _androidSdk = 0;
  int _duplicatesDropped = 0;
  Position? _lastKnownPos;

  final List<_CustomTagEntry> _customTagEntries = [];
  final Map<String, bool> _tagAlertOverrides = {};
  final List<_ExtraDetailEntry> _extraDetails = [];
  final Map<String, String> _peerLabels = {};
  final Map<String, String> _connectedPeers = {};
  final Set<String> _requestingPeers = {};
  final List<SosMessage> _allMessages = [];
  final Set<String> _seenIds = {};
  final Set<String> _deletedIds = {};
  final Set<String> _selectedArchiveIds = {};
  final Set<String> _selectedMessageIds = {};
  final Set<String> _selectedFilterTags = {};
  final List<String> _consoleLogs = [];

  int _computeDynamicMaxHops({required bool isAlert}) {
    int baseHops = isAlert ? 6 : 4;
    final peerCount = _connectedPeers.length;
    if (peerCount >= 4) {
      baseHops -= 1;
    } else if (peerCount <= 1) {
      baseHops += 1;
    }
    return baseHops.clamp(3, 7);
  }

  bool _isTagAlert(String name, {bool fallback = false}) {
    final key = name.toLowerCase();
    for (final entry in _tagAlertOverrides.entries) {
      if (entry.key.toLowerCase() == key) return entry.value;
    }
    return fallback;
  }

  List<_TagItem> get _allTags {
    final List<_TagItem> combined = [];
    for (final def in _defaultTags) {
      combined.add(
        _TagItem(
          name: def.name,
          subtitle: def.subtitle,
          defaultValue: def.defaultValue,
          icon: def.icon,
          color: def.color,
          isFixed: def.isFixed,
          isCustom: false,
          isMedical: def.isMedical,
          isLocation: def.isLocation,
          sendAsAlert: _isTagAlert(def.name, fallback: def.sendAsAlert),
        ),
      );
    }
    for (final entry in _customTagEntries) {
      combined.add(
        _TagItem(
          name: entry.name,
          subtitle: 'Custom',
          defaultValue: entry.value,
          icon: Icons.label_rounded,
          color: const Color(0xFFA78BFA),
          isFixed: false,
          isCustom: true,
          sendAsAlert: _isTagAlert(entry.name, fallback: entry.sendAsAlert),
        ),
      );
    }
    return combined;
  }

  List<_TagItem> get _homeScreenTiles {
    final sosTag = _tagFor('SOS');
    final locTag = _tagFor('Location');
    final result = <_TagItem>[sosTag, locTag];
    for (final slotName in _editableHomeSlots) {
      if (result.length >= 6) break;
      final found = _allTags.firstWhere(
        (t) => t.name.toLowerCase() == slotName.toLowerCase(),
        orElse: () => _defaultTags[2],
      );
      if (!result.any(
        (r) => r.name.toLowerCase() == found.name.toLowerCase(),
      )) {
        result.add(found);
      }
    }
    return result;
  }

  List<String> get _availableFilterTags {
    final names = <String>[];
    for (final tag in _allTags) {
      if (!names.any((n) => n.toLowerCase() == tag.name.toLowerCase())) {
        names.add(tag.name);
      }
    }
    return names;
  }

  List<SosMessage> get _activeAlertsList => _allMessages
      .where((m) => !m.isArchived && m.isAlertItem)
      .toList(growable: false);

  List<SosMessage> get _activeMessagesList => _allMessages
      .where((m) => !m.isArchived && !m.isAlertItem)
      .toList(growable: false);

  List<SosMessage> get _archivedMessages =>
      _allMessages.where((m) => m.isArchived).toList(growable: false);

  Map<String, List<SosMessage>> get _archivedByDate {
    final Map<String, List<SosMessage>> grouped = {};
    for (final msg in _archivedMessages) {
      grouped.putIfAbsent(msg.dateKey, () => []).add(msg);
    }
    final sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return {for (final k in sortedKeys) k: grouped[k]!};
  }

  bool get _hasPersonalDetails {
    return _medName.trim().isNotEmpty ||
        _medPhone.trim().isNotEmpty ||
        _medParentPhone.trim().isNotEmpty ||
        _medAddress.trim().isNotEmpty ||
        _medIdName.trim().isNotEmpty ||
        _medIdNumber.trim().isNotEmpty ||
        _extraDetails.isNotEmpty;
  }

  String get _displayIdentity {
    final clean = _deviceLabel.trim();
    if (clean.isEmpty) {
      return '$_fallbackNodeId (Owner)';
    }
    return '$clean (Owner)';
  }

  String get _guardianSummary {
    final n = _guardianName.trim();
    final p = _guardianPhone.trim();
    if (n.isEmpty && p.isEmpty) return 'No guardian set';
    if (p.isEmpty) return n;
    if (n.isEmpty) return p;
    return '$n • $p';
  }

  String _autoDeleteLabel(int days) {
    if (days <= 0) return 'Never';
    if (days == 1) return '1 Day';
    return '$days Days';
  }

  String _buildMedicalDetailsSummary() {
    final parts = <String>[];
    if (_medName.trim().isNotEmpty) parts.add('Name: ${_medName.trim()}');
    if (_medPhone.trim().isNotEmpty) parts.add('Phone: ${_medPhone.trim()}');
    if (_medParentPhone.trim().isNotEmpty) {
      parts.add('Guardian/Parent Phone: ${_medParentPhone.trim()}');
    }
    if (_medAddress.trim().isNotEmpty) {
      parts.add('Address: ${_medAddress.trim()}');
    }
    if (_medIdName.trim().isNotEmpty || _medIdNumber.trim().isNotEmpty) {
      final idLabel = _medIdName.trim().isEmpty ? 'ID' : _medIdName.trim();
      final idVal = _medIdNumber.trim();
      parts.add(idVal.isEmpty ? 'ID Type: $idLabel' : '$idLabel: $idVal');
    }
    for (final extra in _extraDetails) {
      if (extra.label.trim().isNotEmpty || extra.value.trim().isNotEmpty) {
        parts.add('${extra.label.trim()}: ${extra.value.trim()}');
      }
    }
    if (parts.isEmpty) {
      return 'Medical info requested (no personal details saved yet).';
    }
    return 'PERSONAL & MEDICAL DETAILS -> ${parts.join(' | ')}';
  }

  void _disposeControllersLater(List<TextEditingController> ctrls) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in ctrls) {
        c.dispose();
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _syncForegroundService();
    WidgetsBinding.instance.addObserver(this);
    _liquidAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _reloadAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _loadPrefsAndDeferStartup();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !_backgroundModeEnabled) {
      Nearby().stopAdvertising();
      Nearby().stopDiscovery();
    } else if (state == AppLifecycleState.resumed &&
        !_meshActive &&
        _permissionsReady) {
      _resetAndStartMesh();
    }
  }

  void _onReloadPressed() {
    _reloadAnimController.forward(from: 0.0);
    _resetAndStartMesh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reloadAnimController.dispose();
    _liquidAnimController.dispose();
    _deviceNameController.dispose();
    _customTagNameController.dispose();
    _customTagValueController.dispose();
    _medNameController.dispose();
    _medPhoneController.dispose();
    _medParentPhoneController.dispose();
    _medAddressController.dispose();
    _medIdNameController.dispose();
    _medIdNumberController.dispose();
    _extraLabelController.dispose();
    _extraValueController.dispose();
    _guardianNameController.dispose();
    _guardianPhoneController.dispose();
    _msgInputController.dispose();
    Nearby().stopAllEndpoints();
    Nearby().stopAdvertising();
    Nearby().stopDiscovery();
    super.dispose();
  }

  void _log(String line) {
    if (!mounted) return;
    final now = TimeOfDay.now().format(context);
    setState(() {
      _consoleLogs.insert(0, '[$now] $line');
      if (_consoleLogs.length > 80) _consoleLogs.removeLast();
    });
  }

  Future<void> _syncForegroundService() async {
    try {
      if (!_backgroundModeEnabled) {
        await FlutterForegroundTask.stopService();
        return;
      }

      final perm = await FlutterForegroundTask.checkNotificationPermission();
      if (perm != NotificationPermission.granted) {
        await FlutterForegroundTask.requestNotificationPermission();
      }

      FlutterForegroundTask.init(
        androidNotificationOptions: AndroidNotificationOptions(
          channelId: 'offline_sos_mesh_service',
          channelName: 'Offline SOS Mesh Connection',
          channelDescription: 'Keeps Offline SOS mesh active in the background',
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

      const statusText = 'Mesh active • Running in background';

      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.updateService(
          notificationTitle: 'Offline SOS',
          notificationText: statusText,
        );
      } else {
        await FlutterForegroundTask.startService(
          notificationTitle: 'Offline SOS',
          notificationText: statusText,
        );
      }
    } catch (_) {}
  }

  Future<void> _initNotifications() async {
    try {
      final androidInit = AndroidInitializationSettings(
        '@drawable/ic_notification',
      );
      final initSettings = InitializationSettings(android: androidInit);
      await _notificationsPlugin.initialize(settings: initSettings);
    } catch (_) {}
  }

  Future<void> _showIncomingNotification(SosMessage msg) async {
    if (_notifMode == 'off') return;
    final isAlert = msg.isAlertItem;
    if (_notifMode == 'alerts' && !isAlert) return;
    if (_notifMode == 'messages' && isAlert) return;

    final androidDetails = AndroidNotificationDetails(
      isAlert ? 'offline_sos_alerts' : 'offline_sos_messages',
      isAlert ? 'Emergency Alerts' : 'Mesh Messages',
      channelDescription: isAlert
          ? 'High-priority offline SOS and emergency alerts'
          : 'Standard offline mesh messages',
      importance: isAlert ? Importance.max : Importance.defaultImportance,
      priority: isAlert ? Priority.high : Priority.defaultPriority,
    );

    await _notificationsPlugin.show(
      id: msg.messageId.hashCode,
      title: '${msg.category} • ${msg.senderNode}',
      body: msg.text,
      notificationDetails: NotificationDetails(android: androidDetails),
    );
  }

  Future<void> _setNotifMode(String mode) async {
    if (mode != 'off' && Platform.isAndroid && _androidSdk >= 33) {
      await Permission.notification.request();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefNotifMode, mode);
    if (!mounted) return;
    setState(() => _notifMode = mode);
    _log('Notification filter set to $mode');
  }

  Future<void> _setBackgroundMode(bool enabled) async {
    if (enabled && Platform.isAndroid) {
      await Permission.ignoreBatteryOptimizations.request();
      if (_androidSdk >= 33) {
        await Permission.notification.request();
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefBackgroundMode, enabled);
    if (!mounted) return;
    setState(() => _backgroundModeEnabled = enabled);
    await _syncForegroundService();
    _log('Background mesh ${enabled ? "enabled" : "disabled"}');
  }

  Future<void> _persistMessagesAndRetention() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = _allMessages.map((m) => jsonEncode(m.toJson())).toList();
    await prefs.setStringList(_prefMessages, encoded);
    await prefs.setInt(_prefAutoDeleteDays, _autoDeleteDays);
  }

  Future<void> _persistSlotTags() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefSlotTags, _editableHomeSlots);
  }

  Future<void> _persistTagAlertMap() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefTagAlertMap, jsonEncode(_tagAlertOverrides));
  }

  Future<void> _toggleTagAlertMode(String tagName, bool asAlert) async {
    setState(() {
      _tagAlertOverrides[tagName] = asAlert;
    });
    await _persistTagAlertMap();
    _log('$tagName set to ${asAlert ? "Alert" : "Message"}');
  }

  void _pruneExpiredMessages() {
    if (_autoDeleteDays <= 0) return;
    final cutoff = DateTime.now().subtract(Duration(days: _autoDeleteDays));
    _allMessages.removeWhere((m) => m.parsedTime.isBefore(cutoff));
    _selectedArchiveIds.removeWhere(
      (id) => !_allMessages.any((m) => m.messageId == id && m.isArchived),
    );
  }

  Future<void> _setAutoDeleteDays(int days) async {
    _autoDeleteDays = days;
    _pruneExpiredMessages();
    await _persistMessagesAndRetention();
    if (!mounted) return;
    setState(() {});
    _log('Auto-delete set to ${_autoDeleteLabel(days)}');
  }

  Future<void> _toggleArchiveItem(
    String messageId, {
    required bool archive,
  }) async {
    final idx = _allMessages.indexWhere((m) => m.messageId == messageId);
    if (idx < 0) return;
    _allMessages[idx] = _allMessages[idx].copyWith(isArchived: archive);
    if (!archive) {
      _selectedArchiveIds.remove(messageId);
    }
    await _persistMessagesAndRetention();
    if (!mounted) return;
    setState(() {});
  }

  void _toggleSelectArchiveMessage(String messageId) {
    setState(() {
      if (_selectedArchiveIds.contains(messageId)) {
        _selectedArchiveIds.remove(messageId);
      } else {
        _selectedArchiveIds.add(messageId);
      }
    });
  }

  void _toggleSelectAllArchive() {
    final ids = _archivedMessages.map((m) => m.messageId).toList();
    setState(() {
      if (ids.isNotEmpty && _selectedArchiveIds.length == ids.length) {
        _selectedArchiveIds.clear();
      } else {
        _selectedArchiveIds
          ..clear()
          ..addAll(ids);
      }
    });
  }

  Future<void> _deleteSelectedArchiveMessages() async {
    if (_selectedArchiveIds.isEmpty) return;
    _deletedIds.addAll(_selectedArchiveIds);
    _seenIds.addAll(_selectedArchiveIds);
    _allMessages.removeWhere((m) => _selectedArchiveIds.contains(m.messageId));
    _selectedArchiveIds.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefDeletedIds, _deletedIds.toList());
    await _persistMessagesAndRetention();
    if (!mounted) return;
    setState(() {});
    _log('Deleted selected archived messages');
  }

  Future<void> _unarchiveSelectedMessages() async {
    if (_selectedArchiveIds.isEmpty) return;
    for (int i = 0; i < _allMessages.length; i++) {
      if (_selectedArchiveIds.contains(_allMessages[i].messageId)) {
        _allMessages[i] = _allMessages[i].copyWith(isArchived: false);
      }
    }
    _selectedArchiveIds.clear();
    await _persistMessagesAndRetention();
    if (!mounted) return;
    setState(() {});
    _log('Unarchived selected messages');
  }

  void _toggleSelectMessage(String messageId) {
    setState(() {
      if (_selectedMessageIds.contains(messageId)) {
        _selectedMessageIds.remove(messageId);
      } else {
        _selectedMessageIds.add(messageId);
      }
    });
  }

  Future<void> _archiveMessageIds(Iterable<String> messageIds) async {
    final idSet = messageIds.toSet();
    if (idSet.isEmpty) return;
    bool changed = false;
    for (int i = 0; i < _allMessages.length; i++) {
      if (idSet.contains(_allMessages[i].messageId) &&
          !_allMessages[i].isArchived) {
        _allMessages[i] = _allMessages[i].copyWith(isArchived: true);
        changed = true;
      }
    }
    _selectedMessageIds.removeAll(idSet);
    if (!changed) return;
    await _persistMessagesAndRetention();
    if (!mounted) return;
    setState(() {});
    _log('Archived ${idSet.length} item(s)');
  }

  Future<void> _openSelectCategoryArchiveSheet(
    List<SosMessage> activePool,
  ) async {
    if (activePool.isEmpty) return;
    final countsByCategory = <String, int>{};
    for (final m in activePool) {
      countsByCategory[m.category] = (countsByCategory[m.category] ?? 0) + 1;
    }
    final categories = countsByCategory.keys.toList();

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: const Color(0xFF0E131F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Archive by Category / Tag',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Select all active items in a tag and archive them at once:',
                  style: TextStyle(fontSize: 12.5, color: Colors.white60),
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: categories.length,
                    itemBuilder: (_, idx) {
                      final cat = categories[idx];
                      final tagItem = _tagFor(cat);
                      final count = countsByCategory[cat] ?? 0;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(tagItem.icon, color: tagItem.color),
                        title: Text(cat),
                        subtitle: Text('$count item(s)'),
                        trailing: TextButton(
                          onPressed: () async {
                            final matchingIds = activePool
                                .where((m) => m.category == cat)
                                .map((m) => m.messageId)
                                .toList();
                            Navigator.of(sheetCtx).pop();
                            await _archiveMessageIds(matchingIds);
                          },
                          child: const Text('Archive All'),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openFilterMenu() async {
    final validTags = _availableFilterTags;
    _selectedFilterTags.removeWhere(
      (sel) => !validTags.any((v) => v.toLowerCase() == sel.toLowerCase()),
    );

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: const Color(0xFF0E131F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Filter by Tags',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            setState(() => _selectedFilterTags.clear());
                            setSheetState(() {});
                          },
                          child: const Text('Clear All'),
                        ),
                      ],
                    ),
                    const Divider(height: 1, color: Colors.white12),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: validTags.length,
                        itemBuilder: (_, idx) {
                          final tagName = validTags[idx];
                          final tagItem = _tagFor(tagName);
                          final checked = _selectedFilterTags.any(
                            (s) => s.toLowerCase() == tagName.toLowerCase(),
                          );
                          return CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: checked,
                            secondary: Icon(
                              tagItem.icon,
                              size: 20,
                              color: tagItem.color,
                            ),
                            title: Text(tagName),
                            onChanged: (val) {
                              setState(() {
                                if (val == true) {
                                  _selectedFilterTags.add(tagName);
                                } else {
                                  _selectedFilterTags.removeWhere(
                                    (s) =>
                                        s.toLowerCase() ==
                                        tagName.toLowerCase(),
                                  );
                                }
                              });
                              setSheetState(() {});
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      child: const Text('Apply Filter'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openSlotTagPicker(int editableSlotIndex) async {
    final choices = _allTags.where((t) => !t.isFixed).toList(growable: false);

    final pickedName = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      backgroundColor: const Color(0xFF0E131F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Switch Home Tag Slot',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: choices.length,
                    itemBuilder: (_, idx) {
                      final t = choices[idx];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(t.icon, size: 20, color: t.color),
                        title: Text(t.name),
                        subtitle: Text(
                          t.defaultValue != null && t.defaultValue!.isNotEmpty
                              ? '${t.sendAsAlert ? "Alert" : "Message"} • ${t.defaultValue}'
                              : (t.sendAsAlert ? 'Alert' : 'Message'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white54,
                          ),
                        ),
                        onTap: () => Navigator.of(sheetCtx).pop(t.name),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || pickedName == null || pickedName.isEmpty) return;
    if (editableSlotIndex >= 0 &&
        editableSlotIndex < _editableHomeSlots.length) {
      setState(() {
        _editableHomeSlots[editableSlotIndex] = pickedName;
        _selectedTag = pickedName;
      });
      await _persistSlotTags();
    }
  }

  Future<void> _openTagManagerSheet() async {
    final searchCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      backgroundColor: const Color(0xFF0E131F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final query = searchCtrl.text.trim().toLowerCase();
            final allList = _allTags;
            final filtered = query.isEmpty
                ? allList
                : allList
                      .where((t) => t.name.toLowerCase().contains(query))
                      .toList();

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 12,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 14,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: const Color(0xFF38BDF8).withAlpha(35),
                          ),
                          child: const Icon(
                            Icons.style_rounded,
                            size: 20,
                            color: Color(0xFF38BDF8),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Tag Routing & Manager',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: searchCtrl,
                      onChanged: (_) => setSheetState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search tags...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        filled: true,
                        fillColor: const Color(0xFF06080E),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF06080E),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Add Custom Tag',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _customTagNameController,
                            decoration: InputDecoration(
                              hintText: 'Tag name (e.g. Evac Gate)',
                              hintStyle: const TextStyle(
                                fontSize: 12.5,
                                color: Colors.white38,
                              ),
                              filled: true,
                              fillColor: const Color(0xFF0E131F),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _customTagValueController,
                            decoration: InputDecoration(
                              hintText: 'Default message / note',
                              hintStyle: const TextStyle(
                                fontSize: 12.5,
                                color: Colors.white38,
                              ),
                              filled: true,
                              fillColor: const Color(0xFF0E131F),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0E131F),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<bool>(
                                      value: _customNewTagAsAlert,
                                      dropdownColor: const Color(0xFF0E131F),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: _customNewTagAsAlert
                                            ? const Color(0xFFFF453A)
                                            : const Color(0xFF38BDF8),
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: false,
                                          child: Text('Route: Message'),
                                        ),
                                        DropdownMenuItem(
                                          value: true,
                                          child: Text('Route: Alert'),
                                        ),
                                      ],
                                      onChanged: (val) {
                                        if (val != null) {
                                          setSheetState(
                                            () => _customNewTagAsAlert = val,
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: () async {
                                  await _addCustomTagFromSettings();
                                  setSheetState(() {});
                                },
                                child: const Text('Add Tag'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Divider(height: 1, color: Colors.white12),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        itemBuilder: (_, idx) {
                          final tag = filtered[idx];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Icon(tag.icon, size: 18, color: tag.color),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tag.name,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (tag.defaultValue != null &&
                                          tag.defaultValue!.isNotEmpty)
                                        Text(
                                          tag.defaultValue!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: Colors.white54,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF06080E),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.white12),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<bool>(
                                      value: tag.sendAsAlert,
                                      dropdownColor: const Color(0xFF0E131F),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: tag.sendAsAlert
                                            ? const Color(0xFFFF453A)
                                            : const Color(0xFF38BDF8),
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: true,
                                          child: Text('Alert'),
                                        ),
                                        DropdownMenuItem(
                                          value: false,
                                          child: Text('Message'),
                                        ),
                                      ],
                                      onChanged: (val) async {
                                        if (val != null) {
                                          await _toggleTagAlertMode(
                                            tag.name,
                                            val,
                                          );
                                          setSheetState(() {});
                                        }
                                      },
                                    ),
                                  ),
                                ),
                                if (tag.isCustom)
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 19,
                                      color: Color(0xFFFF453A),
                                    ),
                                    onPressed: () async {
                                      await _deleteCustomTag(tag.name);
                                      setSheetState(() {});
                                    },
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    _disposeControllersLater([searchCtrl]);
  }

  Future<void> _loadPrefsAndDeferStartup() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString(_prefDeviceName) ?? '';
    String resolvedDeviceName = savedName.trim();
    if (resolvedDeviceName.isEmpty && Platform.isAndroid) {
      try {
        final androidInfo = await DeviceInfoPlugin().androidInfo;
        resolvedDeviceName = androidInfo.model.trim();
      } catch (_) {}
    }
    if (resolvedDeviceName.isEmpty) {
      resolvedDeviceName = _fallbackNodeId;
    }
    final savedPin = prefs.getString(_prefPinCode);
    final savedQ = prefs.getString(_prefSecQuestion);
    final savedA = prefs.getString(_prefSecAnswer) ?? '';
    final savedTagList =
        prefs.getStringList(_prefCustomTagEntries) ?? const <String>[];
    final rawAlertMap = prefs.getString(_prefTagAlertMap);
    final savedSlots = prefs.getStringList(_prefSlotTags);
    final savedExtraList =
        prefs.getStringList(_prefExtraDetails) ?? const <String>[];
    final savedGName = prefs.getString(_prefGuardianName) ?? '';
    final savedGPhone = prefs.getString(_prefGuardianPhone) ?? '';
    final savedRetention = prefs.getInt(_prefAutoDeleteDays) ?? 7;
    final savedNotif = prefs.getString(_prefNotifMode) ?? 'both';
    final savedBg = prefs.getBool(_prefBackgroundMode) ?? true;
    final savedDeletedList =
        prefs.getStringList(_prefDeletedIds) ?? const <String>[];
    final mName = prefs.getString(_prefMedName) ?? '';
    final mPhone = prefs.getString(_prefMedPhone) ?? '';
    final mParent = prefs.getString(_prefMedParentPhone) ?? '';
    final mAddr = prefs.getString(_prefMedAddress) ?? '';
    final mIdName = prefs.getString(_prefMedIdName) ?? '';
    final mIdNum = prefs.getString(_prefMedIdNumber) ?? '';

    final parsedTags = <_CustomTagEntry>[];
    for (final raw in savedTagList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final entry = _CustomTagEntry.fromJson(decoded);
          if (entry.name.trim().isNotEmpty) parsedTags.add(entry);
        }
      } catch (_) {}
    }

    final parsedAlertMap = <String, bool>{};
    if (rawAlertMap != null && rawAlertMap.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawAlertMap);
        if (decoded is Map<String, dynamic>) {
          for (final e in decoded.entries) {
            if (e.value is bool) parsedAlertMap[e.key] = e.value as bool;
          }
        }
      } catch (_) {}
    }

    final parsedExtras = <_ExtraDetailEntry>[];
    for (final raw in savedExtraList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final entry = _ExtraDetailEntry.fromJson(decoded);
          if (entry.label.trim().isNotEmpty || entry.value.trim().isNotEmpty) {
            parsedExtras.add(entry);
          }
        }
      } catch (_) {}
    }

    final savedMsgList = prefs.getStringList(_prefMessages) ?? const <String>[];
    final parsedMsgs = <SosMessage>[];
    for (final raw in savedMsgList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final msg = SosMessage.fromJson(decoded);
          if (msg.messageId.isNotEmpty) parsedMsgs.add(msg);
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _deviceLabel = resolvedDeviceName;
      _pinCode = (savedPin != null && RegExp(r'^\d{4}$').hasMatch(savedPin))
          ? savedPin
          : null;
      _secQuestion = (savedQ != null && _securityQuestions.contains(savedQ))
          ? savedQ
          : _securityQuestions.first;
      _secAnswer = savedA;
      _guardianName = savedGName;
      _guardianPhone = savedGPhone;
      _autoDeleteDays = _autoDeleteOptions.contains(savedRetention)
          ? savedRetention
          : 7;
      _notifMode = ['both', 'alerts', 'messages', 'off'].contains(savedNotif)
          ? savedNotif
          : 'both';
      _backgroundModeEnabled = savedBg;

      if (savedSlots != null && savedSlots.length >= 4) {
        _editableHomeSlots = savedSlots.take(4).toList();
      }

      _medName = mName;
      _medPhone = mPhone;
      _medParentPhone = mParent;
      _medAddress = mAddr;
      _medIdName = mIdName;
      _medIdNumber = mIdNum;

      _deviceNameController.text = _deviceLabel;
      _guardianNameController.text = _guardianName;
      _guardianPhoneController.text = _guardianPhone;
      _medNameController.text = _medName;
      _medPhoneController.text = _medPhone;
      _medParentPhoneController.text = _medParentPhone;
      _medAddressController.text = _medAddress;
      _medIdNameController.text = _medIdName;
      _medIdNumberController.text = _medIdNumber;

      _customTagEntries
        ..clear()
        ..addAll(parsedTags);

      _tagAlertOverrides
        ..clear()
        ..addAll(parsedAlertMap);

      _extraDetails
        ..clear()
        ..addAll(parsedExtras);

      _deletedIds
        ..clear()
        ..addAll(savedDeletedList);
      _allMessages
        ..clear()
        ..addAll(parsedMsgs.where((m) => !_deletedIds.contains(m.messageId)));
      _pruneExpiredMessages();
      _seenIds
        ..clear()
        ..addAll(_allMessages.map((m) => m.messageId))
        ..addAll(_deletedIds);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _initNotifications();
      await _syncForegroundService();
      await _persistMessagesAndRetention();
      await _bootstrapMesh();
    });
  }

  Future<void> _persistExtraDetails() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = _extraDetails.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_prefExtraDetails, encoded);
  }

  Future<void> _addExtraPersonalDetail() async {
    final lbl = _extraLabelController.text.trim();
    final val = _extraValueController.text.trim();
    if (lbl.isEmpty && val.isEmpty) return;

    _extraDetails.add(
      _ExtraDetailEntry(label: lbl.isEmpty ? 'Detail' : lbl, value: val),
    );
    await _persistExtraDetails();
    _extraLabelController.clear();
    _extraValueController.clear();
    if (!mounted) return;
    setState(() {});
    _log('Added extra personal detail');
  }

  Future<void> _removeExtraPersonalDetail(int index) async {
    if (index < 0 || index >= _extraDetails.length) return;
    _extraDetails.removeAt(index);
    await _persistExtraDetails();
    if (!mounted) return;
    setState(() {});
    _log('Removed extra personal detail');
  }

  Widget _styledCardInput({
    required TextEditingController controller,
    required String hintText,
    TextInputType? keyboardType,
    int? maxLength,
    bool obscureText = false,
    String? errorText,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A0F1C),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: errorText != null ? const Color(0xFFFF453A) : Colors.white12,
        ),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLength: maxLength,
        obscureText: obscureText,
        style: const TextStyle(fontSize: 14, color: Colors.white),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(fontSize: 13, color: Colors.white38),
          counterText: '',
          errorText: errorText,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  Future<bool> _showFirstTimePinSetupDialog() async {
    final pinCtrl = TextEditingController();
    final ansCtrl = TextEditingController();
    String selectedQ = _secQuestion;
    String? errorMsg;
    bool saving = false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlg) {
            return Dialog(
              backgroundColor: const Color(0xFF0E131F),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: const Color(0xFFFF3B30).withAlpha(110)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: const Color(0xFFFF3B30).withAlpha(32),
                          ),
                          child: const Icon(
                            Icons.lock_rounded,
                            size: 20,
                            color: Color(0xFFFF3B30),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Create 4-Digit PIN',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Set a 4-digit numeric PIN and a security question for Owner, Tech Mode, and Medical details.',
                      style: TextStyle(fontSize: 12.5, color: Colors.white60),
                    ),
                    const SizedBox(height: 12),
                    _styledCardInput(
                      controller: pinCtrl,
                      hintText: '4-digit number PIN',
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      obscureText: true,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Security Question',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 6),
                    RadioGroup<String>(
                      groupValue: selectedQ,
                      onChanged: (val) {
                        if (val != null) setDlg(() => selectedQ = val);
                      },
                      child: Column(
                        children: _securityQuestions
                            .map(
                              (q) => Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                decoration: BoxDecoration(
                                  color: selectedQ == q
                                      ? const Color(0xFF162238)
                                      : const Color(0xFF0A0F1C),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selectedQ == q
                                        ? const Color(0xFF38BDF8)
                                        : Colors.white10,
                                  ),
                                ),
                                child: RadioListTile<String>(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  dense: true,
                                  title: Text(
                                    q,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                  value: q,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _styledCardInput(
                      controller: ansCtrl,
                      hintText: 'Security answer',
                      errorText: errorMsg,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: saving
                                ? null
                                : () => Navigator.of(ctx).pop(false),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF3B30),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: saving
                                ? null
                                : () async {
                                    final p = pinCtrl.text.trim();
                                    final a = ansCtrl.text.trim().toLowerCase();
                                    if (!RegExp(r'^\d{4}$').hasMatch(p)) {
                                      setDlg(
                                        () => errorMsg = 'Enter 4 digits.',
                                      );
                                      return;
                                    }
                                    if (a.isEmpty) {
                                      setDlg(
                                        () =>
                                            errorMsg = 'Enter security answer.',
                                      );
                                      return;
                                    }
                                    setDlg(() => saving = true);
                                    final prefs =
                                        await SharedPreferences.getInstance();
                                    await prefs.setString(_prefPinCode, p);
                                    await prefs.setString(
                                      _prefSecQuestion,
                                      selectedQ,
                                    );
                                    await prefs.setString(_prefSecAnswer, a);
                                    if (mounted) {
                                      setState(() {
                                        _pinCode = p;
                                        _secQuestion = selectedQ;
                                        _secAnswer = a;
                                      });
                                    }
                                    if (ctx.mounted) {
                                      Navigator.of(ctx).pop(true);
                                    }
                                  },
                            child: const Text('Save PIN'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    _disposeControllersLater([pinCtrl, ansCtrl]);
    return result == true;
  }

  Future<bool> _showForgotPinResetDialog() async {
    final ansCtrl = TextEditingController();
    final newPinCtrl = TextEditingController();
    String? errorMsg;
    bool resetting = false;

    final resetOk = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlg) {
            return Dialog(
              backgroundColor: const Color(0xFF0E131F),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: const Color(0xFF38BDF8).withAlpha(110)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Reset 4-Digit PIN',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0F1C),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Text(
                        _secQuestion,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _styledCardInput(
                      controller: ansCtrl,
                      hintText: 'Answer security question',
                    ),
                    const SizedBox(height: 10),
                    _styledCardInput(
                      controller: newPinCtrl,
                      hintText: 'New 4-digit PIN',
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      obscureText: true,
                      errorText: errorMsg,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: resetting
                                ? null
                                : () => Navigator.of(ctx).pop(false),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0284C7),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: resetting
                                ? null
                                : () async {
                                    final givenAns = ansCtrl.text
                                        .trim()
                                        .toLowerCase();
                                    final newPin = newPinCtrl.text.trim();
                                    if (givenAns !=
                                        _secAnswer.trim().toLowerCase()) {
                                      setDlg(
                                        () => errorMsg = 'Incorrect answer.',
                                      );
                                      return;
                                    }
                                    if (!RegExp(r'^\d{4}$').hasMatch(newPin)) {
                                      setDlg(
                                        () => errorMsg = 'Enter 4-digit PIN.',
                                      );
                                      return;
                                    }
                                    setDlg(() => resetting = true);
                                    final prefs =
                                        await SharedPreferences.getInstance();
                                    await prefs.setString(_prefPinCode, newPin);
                                    if (mounted) {
                                      setState(() => _pinCode = newPin);
                                    }
                                    if (ctx.mounted) {
                                      Navigator.of(ctx).pop(true);
                                    }
                                  },
                            child: const Text('Reset PIN'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    _disposeControllersLater([ansCtrl, newPinCtrl]);
    return resetOk == true;
  }

  Future<bool> _ensurePinUnlocked({required String actionLabel}) async {
    if (_pinCode == null || !RegExp(r'^\d{4}$').hasMatch(_pinCode!)) {
      return await _showFirstTimePinSetupDialog();
    }

    final pinCtrl = TextEditingController();
    String? errorMsg;

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlg) {
            return Dialog(
              backgroundColor: const Color(0xFF0E131F),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Colors.white12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Unlock with 4-Digit PIN',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enter 4-digit PIN for $actionLabel.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.white60,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _styledCardInput(
                      controller: pinCtrl,
                      hintText: '4-digit PIN',
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      obscureText: true,
                      errorText: errorMsg,
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () async {
                          final reset = await _showForgotPinResetDialog();
                          if (reset && ctx.mounted) {
                            Navigator.of(ctx).pop(true);
                          }
                        },
                        child: const Text('Forgot PIN? Reset'),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF3B30),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              if (pinCtrl.text.trim() != _pinCode) {
                                setDlg(() => errorMsg = 'Incorrect PIN.');
                                return;
                              }
                              Navigator.of(ctx).pop(true);
                            },
                            child: const Text('Unlock'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    _disposeControllersLater([pinCtrl]);
    return ok == true;
  }

  Future<void> _onOwnerTogglePressed() async {
    if (_showOwnerEditor) {
      setState(() => _showOwnerEditor = false);
      return;
    }
    if (!_ownerUnlocked) {
      final allowed = await _ensurePinUnlocked(
        actionLabel: 'Owner & Personal Details',
      );
      if (!allowed || !mounted) return;
      _ownerUnlocked = true;
    }
    if (!mounted) return;
    setState(() {
      _deviceNameController.text = _deviceLabel;
      _medNameController.text = _medName;
      _medPhoneController.text = _medPhone;
      _medParentPhoneController.text = _medParentPhone;
      _medAddressController.text = _medAddress;
      _medIdNameController.text = _medIdName;
      _medIdNumberController.text = _medIdNumber;
      _showOwnerEditor = true;
      _showGuardianEditor = false;
    });
  }

  Future<void> _onModeTogglePressed() async {
    if (_technicalMode) {
      setState(() => _technicalMode = false);
      return;
    }
    if (!_techUnlocked) {
      final allowed = await _ensurePinUnlocked(actionLabel: 'Tech Mode');
      if (!allowed || !mounted) return;
      _techUnlocked = true;
    }
    if (!mounted) return;
    setState(() => _technicalMode = true);
  }

  Future<void> _persistCustomTags() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = _customTagEntries
        .map((e) => jsonEncode(e.toJson()))
        .toList();
    await prefs.setStringList(_prefCustomTagEntries, encoded);
  }

  Future<void> _addCustomTagFromSettings() async {
    final name = _customTagNameController.text.trim();
    final val = _customTagValueController.text.trim();
    if (name.isEmpty) return;

    final isBuiltIn = _defaultTags.any(
      (t) => t.name.toLowerCase() == name.toLowerCase(),
    );
    if (isBuiltIn) return;

    final existingIdx = _customTagEntries.indexWhere(
      (e) => e.name.toLowerCase() == name.toLowerCase(),
    );
    if (existingIdx >= 0) {
      _customTagEntries[existingIdx] = _CustomTagEntry(
        name: _customTagEntries[existingIdx].name,
        value: val,
        sendAsAlert: _customNewTagAsAlert,
      );
    } else {
      _customTagEntries.add(
        _CustomTagEntry(
          name: name,
          value: val,
          sendAsAlert: _customNewTagAsAlert,
        ),
      );
    }
    _tagAlertOverrides[name] = _customNewTagAsAlert;

    await _persistCustomTags();
    await _persistTagAlertMap();
    _customTagNameController.clear();
    _customTagValueController.clear();

    if (!mounted) return;
    setState(() {
      _editableHomeSlots[0] = name;
      _selectedTag = name;
      _selectedFilterTags.add(name);
      _customNewTagAsAlert = false;
    });
    await _persistSlotTags();
    _log('Added custom tag "$name"');
  }

  Future<void> _deleteCustomTag(String name) async {
    final isBuiltIn = _defaultTags.any(
      (t) => t.name.toLowerCase() == name.toLowerCase(),
    );
    if (isBuiltIn) return;

    _customTagEntries.removeWhere(
      (e) => e.name.toLowerCase() == name.toLowerCase(),
    );
    _tagAlertOverrides.removeWhere(
      (k, _) => k.toLowerCase() == name.toLowerCase(),
    );
    await _persistCustomTags();
    await _persistTagAlertMap();
    if (!mounted) return;
    setState(() {
      for (int i = 0; i < _editableHomeSlots.length; i++) {
        if (_editableHomeSlots[i].toLowerCase() == name.toLowerCase()) {
          _editableHomeSlots[i] = 'Chat';
        }
      }
      if (_selectedTag.toLowerCase() == name.toLowerCase()) {
        _selectedTag = 'SOS';
      }
      _selectedFilterTags.removeWhere(
        (s) => s.toLowerCase() == name.toLowerCase(),
      );
    });
    await _persistSlotTags();
    _log('Deleted custom tag "$name"');
  }

  Future<void> _saveOwnerAndPersonalDetails() async {
    final trimmedDevice = _deviceNameController.text.trim();
    final mName = _medNameController.text.trim();
    final mPhone = _medPhoneController.text.trim();
    final mParent = _medParentPhoneController.text.trim();
    final mAddr = _medAddressController.text.trim();
    final mIdName = _medIdNameController.text.trim();
    final mIdNum = _medIdNumberController.text.trim();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefDeviceName, trimmedDevice);
    await prefs.setString(_prefMedName, mName);
    await prefs.setString(_prefMedPhone, mPhone);
    await prefs.setString(_prefMedParentPhone, mParent);
    await prefs.setString(_prefMedAddress, mAddr);
    await prefs.setString(_prefMedIdName, mIdName);
    await prefs.setString(_prefMedIdNumber, mIdNum);
    await _persistExtraDetails();

    if (!mounted) return;
    setState(() {
      _deviceLabel = trimmedDevice;
      _medName = mName;
      _medPhone = mPhone;
      _medParentPhone = mParent;
      _medAddress = mAddr;
      _medIdName = mIdName;
      _medIdNumber = mIdNum;
      _showOwnerEditor = false;
    });
    _log('Saved device name & personal details');
    if (_permissionsReady) {
      await _resetAndStartMesh();
    }
  }

  Future<void> _deletePersonalDetails() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefMedName);
    await prefs.remove(_prefMedPhone);
    await prefs.remove(_prefMedParentPhone);
    await prefs.remove(_prefMedAddress);
    await prefs.remove(_prefMedIdName);
    await prefs.remove(_prefMedIdNumber);
    await prefs.remove(_prefExtraDetails);

    _medNameController.clear();
    _medPhoneController.clear();
    _medParentPhoneController.clear();
    _medAddressController.clear();
    _medIdNameController.clear();
    _medIdNumberController.clear();
    _extraLabelController.clear();
    _extraValueController.clear();

    if (!mounted) return;
    setState(() {
      _medName = '';
      _medPhone = '';
      _medParentPhone = '';
      _medAddress = '';
      _medIdName = '';
      _medIdNumber = '';
      _extraDetails.clear();
    });
    _log('Deleted personal emergency details');
  }

  Future<void> _saveSingleGuardianNoPin() async {
    final gName = _guardianNameController.text.trim();
    final gPhone = _guardianPhoneController.text.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefGuardianName, gName);
    await prefs.setString(_prefGuardianPhone, gPhone);
    if (!mounted) return;
    setState(() {
      _guardianName = gName;
      _guardianPhone = gPhone;
      _showGuardianEditor = false;
    });
    _log('Guardian saved: $_guardianSummary');
  }

  Future<void> _clearSingleGuardianNoPin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefGuardianName);
    await prefs.remove(_prefGuardianPhone);
    _guardianNameController.clear();
    _guardianPhoneController.clear();
    if (!mounted) return;
    setState(() {
      _guardianName = '';
      _guardianPhone = '';
    });
    _log('Guardian cleared');
  }

  Future<void> _openDirectDeviceMenu() async {
    final picked = await showModalBottomSheet<String?>(
      context: context,
      useSafeArea: true,
      backgroundColor: const Color(0xFF0E131F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        final peers = _connectedPeers.entries.toList();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.smartphone_rounded,
                        size: 20,
                        color: Color(0xFF38BDF8),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Direct Device Target',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Text(
                        '${peers.length} online',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF131B2E),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: ListTile(
                    leading: const Icon(
                      Icons.hub_rounded,
                      size: 20,
                      color: Color(0xFFFF6A00),
                    ),
                    title: const Text('All Mesh Peers (Broadcast)'),
                    subtitle: const Text('Use main button for mesh broadcast'),
                    trailing: _selectedTargetPeerId == null
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xFF30D158),
                          )
                        : null,
                    onTap: () => Navigator.of(sheetCtx).pop('__NONE__'),
                  ),
                ),
                const SizedBox(height: 10),
                if (peers.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No connected devices yet. Tap Reset & Restart Mesh if needed.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: peers.length,
                      itemBuilder: (_, idx) {
                        final p = peers[idx];
                        final active = _selectedTargetPeerId == p.key;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xFF142B4D)
                                : const Color(0xFF111827),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: active
                                  ? const Color(0xFF38BDF8)
                                  : Colors.white12,
                            ),
                          ),
                          child: ListTile(
                            leading: Icon(
                              Icons.smartphone_rounded,
                              size: 20,
                              color: active
                                  ? const Color(0xFF38BDF8)
                                  : Colors.white70,
                            ),
                            title: Text(
                              p.value,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: const Text('Direct message & location'),
                            trailing: active
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: Color(0xFF38BDF8),
                                  )
                                : const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Colors.white54,
                                  ),
                            onTap: () => Navigator.of(sheetCtx).pop(p.key),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || picked == null) return;
    setState(() {
      _selectedTargetPeerId = picked == '__NONE__' ? null : picked;
    });
  }

  void _attachPayloadListeners(String endpointId, String peerLabel) {
    _peerLabels[endpointId] = peerLabel;
    Nearby().acceptConnection(
      endpointId,
      onPayLoadRecieved: (endId, payload) => _onPayload(endId, payload),
      onPayloadTransferUpdate: (endId, update) {
        if (!mounted) return;
        if (update.status == PayloadStatus.SUCCESS) {
          _log('Delivered payload to $endId');
        } else if (update.status == PayloadStatus.FAILURE) {
          _log('Payload failed for $endId');
        }
      },
    );
  }

  Future<void> _requestEndpointLink(
    String advName,
    String id,
    String name,
  ) async {
    if (_connectedPeers.containsKey(id) || _requestingPeers.contains(id)) {
      return;
    }
    if (advName.compareTo(name) > 0) {
      return;
    }
    _requestingPeers.add(id);
    try {
      await Nearby().requestConnection(
        advName,
        id,
        onConnectionInitiated: (endId, info) {
          _attachPayloadListeners(endId, info.endpointName);
        },
        onConnectionResult: (endId, status) {
          _requestingPeers.remove(endId);
          if (!mounted) return;
          if (status == Status.CONNECTED) {
            final label = _peerLabels[endId] ?? name;
            setState(() => _connectedPeers[endId] = label);
            _syncMeshAlertsToPeer(endId);
            _log('Linked with $label');
          } else {
            setState(() {
              _connectedPeers.remove(endId);
              if (_selectedTargetPeerId == endId) {
                _selectedTargetPeerId = null;
              }
            });
          }
        },
        onDisconnected: (endId) {
          _requestingPeers.remove(endId);
          if (!mounted) return;
          setState(() {
            _connectedPeers.remove(endId);
            if (_selectedTargetPeerId == endId) {
              _selectedTargetPeerId = null;
            }
          });
        },
      );
    } catch (e) {
      _requestingPeers.remove(id);
      if (e.toString().contains('8003')) {
        if (mounted) {
          setState(() => _connectedPeers[id] = _peerLabels[id] ?? name);
        }
      }
    }
  }

  Future<void> _bootstrapMesh() async {
    if (Platform.isAndroid) {
      final info = await DeviceInfoPlugin().androidInfo;
      _androidSdk = info.version.sdkInt;
    }

    final List<Permission> perms = [Permission.location];
    if (_androidSdk >= 31) {
      perms.addAll([
        Permission.bluetoothScan,
        Permission.bluetoothAdvertise,
        Permission.bluetoothConnect,
      ]);
    }
    if (_androidSdk >= 33) {
      perms.addAll([Permission.nearbyWifiDevices, Permission.notification]);
    }
    if (_backgroundModeEnabled && Platform.isAndroid) {
      perms.add(Permission.ignoreBatteryOptimizations);
    }

    final statuses = await perms.request();
    final locOk = statuses[Permission.location]?.isGranted ?? false;
    final btOk =
        _androidSdk < 31 ||
        ((statuses[Permission.bluetoothScan]?.isGranted ?? false) &&
            (statuses[Permission.bluetoothAdvertise]?.isGranted ?? false) &&
            (statuses[Permission.bluetoothConnect]?.isGranted ?? false));

    if (!locOk || !btOk) {
      _log('Permissions missing on API $_androidSdk');
      return;
    }

    final locEnabled = await Geolocator.isLocationServiceEnabled();
    if (!locEnabled) {
      await Geolocator.openLocationSettings();
      _log('Turn on Location/GPS.');
      return;
    }

    _permissionsReady = true;
    await _resetAndStartMesh();
  }

  Future<void> _resetAndStartMesh() async {
    if (_resettingMesh) return;
    if (!_permissionsReady) {
      await _bootstrapMesh();
      return;
    }

    final stopwatch = Stopwatch()..start();
    _liquidAnimController.repeat(reverse: true);
    if (mounted) {
      setState(() {
        _resettingMesh = true;
        _meshActive = false;
        _resetTimeLabel = 'Resetting...';
        _connectedPeers.clear();
        _peerLabels.clear();
        _requestingPeers.clear();
        _selectedTargetPeerId = null;
      });
    }

    final advName = _displayIdentity;

    try {
      await Nearby().stopAllEndpoints();
      await Nearby().stopAdvertising();
      await Nearby().stopDiscovery();
      await Future<void>.delayed(const Duration(milliseconds: 250));

      await Nearby().startAdvertising(
        advName,
        _strategy,
        serviceId: _serviceId,
        onConnectionInitiated: (id, info) {
          _attachPayloadListeners(id, info.endpointName);
        },
        onConnectionResult: (id, status) {
          _requestingPeers.remove(id);
          if (!mounted) return;
          if (status == Status.CONNECTED) {
            final label = _peerLabels[id] ?? id;
            setState(() => _connectedPeers[id] = label);
            _syncMeshAlertsToPeer(id);
          } else {
            setState(() {
              _connectedPeers.remove(id);
              if (_selectedTargetPeerId == id) _selectedTargetPeerId = null;
            });
          }
        },
        onDisconnected: (id) {
          _requestingPeers.remove(id);
          if (!mounted) return;
          setState(() {
            _connectedPeers.remove(id);
            if (_selectedTargetPeerId == id) _selectedTargetPeerId = null;
          });
        },
      );

      await Nearby().startDiscovery(
        advName,
        _strategy,
        serviceId: _serviceId,
        onEndpointFound: (id, name, sId) {
          _peerLabels[id] = name;
          _requestEndpointLink(advName, id, name);
        },
        onEndpointLost: (id) {
          _requestingPeers.remove(id);
        },
      );

      stopwatch.stop();
      final secText =
          '${(stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(2)}s';
      if (mounted) {
        setState(() {
          _meshActive = true;
          _resetTimeLabel = 'Reset in $secText';
        });
      }
      _log('Mesh reset in $secText');
    } catch (e) {
      stopwatch.stop();
      _log('Mesh reset error: $e');
      if (mounted) {
        setState(() {
          _resetTimeLabel =
              'Error (${(stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(2)}s)';
        });
      }
    } finally {
      _liquidAnimController.stop();
      _liquidAnimController.reset();
      if (mounted) setState(() => _resettingMesh = false);
    }
  }

  Future<void> _onPayload(String senderEndpointId, Payload payload) async {
    if (!mounted) return;
    if (payload.type != PayloadType.BYTES || payload.bytes == null) return;
    final msg = SosMessage.fromBytes(payload.bytes!);
    if (msg == null) return;

    if (_deletedIds.contains(msg.messageId) ||
        _seenIds.contains(msg.messageId)) {
      if (_seenIds.contains(msg.messageId)) {
        setState(() => _duplicatesDropped++);
      }
      return;
    }
    _seenIds.add(msg.messageId);

    final showInFeed =
        !msg.isDirect ||
        msg.targetNode == null ||
        msg.targetNode == _displayIdentity ||
        msg.targetNode == _fallbackNodeId;

    if (showInFeed) {
      final localAlertRoute =
          msg.routeAsAlert ||
          _isTagAlert(msg.category, fallback: msg.isAlertItem);
      final receivedMsg = msg.copyWith(
        deliveryStatus: 'Received',
        routeAsAlert: localAlertRoute,
        isArchived: false,
      );
      _allMessages.insert(0, receivedMsg);
      await _persistMessagesAndRetention();
      await _showIncomingNotification(receivedMsg);
      if (mounted) setState(() {});
    }
    _log('RX ${msg.category} from ${msg.senderNode} (hop ${msg.hopCount})');

    final allowedHops = _computeDynamicMaxHops(isAlert: msg.isAlertItem);
    if (!msg.isDirect && msg.hopCount < allowedHops) {
      final forward = msg.copyWith(hopCount: msg.hopCount + 1);
      final bytes = forward.toBytes();
      for (final peerId in _connectedPeers.keys) {
        if (peerId != senderEndpointId) {
          Nearby().sendBytesPayload(peerId, bytes);
        }
      }
    }
  }

  void _syncMeshAlertsToPeer(String targetEndpointId) {
    for (final alert in _allMessages.where(
      (m) => !m.isArchived && !_deletedIds.contains(m.messageId),
    )) {
      final allowedHops = _computeDynamicMaxHops(isAlert: alert.isAlertItem);
      if (!alert.isDirect && alert.hopCount < allowedHops) {
        final relayed = alert.copyWith(hopCount: alert.hopCount + 1);
        Nearby().sendBytesPayload(targetEndpointId, relayed.toBytes());
      }
    }
  }

  Future<Position?> _fetchGps() async {
    try {
      final serviceOn = await Geolocator.isLocationServiceEnabled();
      if (!serviceOn) {
        return _lastKnownPos;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 5),
        ),
      );
      if (mounted) setState(() => _lastKnownPos = pos);
      return pos;
    } catch (_) {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null && mounted) setState(() => _lastKnownPos = last);
      return last ?? _lastKnownPos;
    }
  }

  Future<void> _sendNow({
    required bool attachLocation,
    required bool forceMeshBroadcast,
    String? overrideTag,
    String? overrideText,
  }) async {
    if (_sending) return;
    final chosenTagName = overrideTag ?? _selectedTag;
    final tagInfo = _tagFor(chosenTagName);
    final shouldAttachLocation = attachLocation || tagInfo.isLocation;
    final routeAlertFlag = tagInfo.sendAsAlert;

    if (tagInfo.isMedical) {
      final pinOk = await _ensurePinUnlocked(
        actionLabel: 'send sensitive Personal & Medical Details',
      );
      if (!pinOk || !mounted) return;
    }

    final stopwatch = Stopwatch()..start();
    setState(() {
      _sending = true;
      _lastSendTimeLabel = 'Sending...';
    });

    try {
      final useDirect = !forceMeshBroadcast && _selectedTargetPeerId != null;
      final targetLabel = useDirect
          ? (_connectedPeers[_selectedTargetPeerId] ??
                _peerLabels[_selectedTargetPeerId] ??
                _selectedTargetPeerId)
          : null;

      final typedText = (overrideText ?? _msgInputController.text).trim();
      final pos = shouldAttachLocation ? await _fetchGps() : null;

      String baseContent;
      if (tagInfo.isMedical) {
        final medSummary = _buildMedicalDetailsSummary();
        baseContent = typedText.isEmpty
            ? medSummary
            : '$medSummary • Note: $typedText';
      } else if (tagInfo.defaultValue != null &&
          tagInfo.defaultValue!.isNotEmpty) {
        baseContent = typedText.isEmpty
            ? '${tagInfo.name}: ${tagInfo.defaultValue}'
            : '${tagInfo.name} (${tagInfo.defaultValue}) • $typedText';
      } else if (tagInfo.isLocation && typedText.isEmpty) {
        baseContent = 'Location share from $_displayIdentity';
      } else {
        baseContent = typedText.isEmpty
            ? (useDirect
                  ? '[$chosenTagName] Message to $targetLabel'
                  : '[$chosenTagName] Broadcast from $_displayIdentity')
            : typedText;
      }

      final finalText = shouldAttachLocation
          ? '$baseContent • Location: ${pos != null ? '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}' : 'GPS unavailable'}'
          : baseContent;

      final msgId =
          '${_fallbackNodeId}_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999)}';

      String statusLabel = 'Queued Offline';
      if (useDirect && _selectedTargetPeerId != null) {
        if (!_connectedPeers.containsKey(_selectedTargetPeerId)) {
          statusLabel = 'Failed';
          _log('Direct target $_selectedTargetPeerId not connected');
        } else {
          try {
            final directMsg = SosMessage(
              messageId: msgId,
              senderNode: _displayIdentity,
              senderRole: 'Owner',
              targetNode: targetLabel,
              isDirect: true,
              category: chosenTagName,
              routeAsAlert: routeAlertFlag,
              text: finalText,
              includesLocation: shouldAttachLocation,
              lat: pos?.latitude,
              lng: pos?.longitude,
              hopCount: 0,
              timestamp: DateTime.now().toIso8601String(),
              deliveryStatus: 'Sent',
            );
            await Nearby().sendBytesPayload(
              _selectedTargetPeerId!,
              directMsg.toBytes(),
            );
            statusLabel = 'Sent';
            _log('Sent DIRECT [$chosenTagName] to $targetLabel');
          } catch (e) {
            statusLabel = 'Failed';
            _log('Direct send failed: $e');
          }
        }
      } else {
        final peerIds = _connectedPeers.keys.toList();
        if (peerIds.isEmpty) {
          statusLabel = 'Queued Offline';
          _log('No connected peers; saved as Queued Offline');
        } else {
          int deliveredCount = 0;
          final meshMsg = SosMessage(
            messageId: msgId,
            senderNode: _displayIdentity,
            senderRole: 'Owner',
            targetNode: null,
            isDirect: false,
            category: chosenTagName,
            routeAsAlert: routeAlertFlag,
            text: finalText,
            includesLocation: shouldAttachLocation,
            lat: pos?.latitude,
            lng: pos?.longitude,
            hopCount: 0,
            timestamp: DateTime.now().toIso8601String(),
            deliveryStatus: 'Sent',
          );
          final payloadBytes = meshMsg.toBytes();
          for (final peerId in peerIds) {
            try {
              await Nearby().sendBytesPayload(peerId, payloadBytes);
              deliveredCount++;
            } catch (e) {
              _log('Mesh send error ($peerId): $e');
            }
          }
          statusLabel = deliveredCount > 0 ? 'Sent' : 'Failed';
          _log(
            'Sent MESH [$chosenTagName] to $deliveredCount/${peerIds.length} peer(s)',
          );
        }
      }

      stopwatch.stop();
      final elapsedText =
          '${(stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(2)}s';

      final storedMsg = SosMessage(
        messageId: msgId,
        senderNode: _displayIdentity,
        senderRole: 'Owner',
        targetNode: targetLabel,
        isDirect: useDirect,
        category: chosenTagName,
        routeAsAlert: routeAlertFlag,
        text: finalText,
        includesLocation: shouldAttachLocation,
        lat: pos?.latitude,
        lng: pos?.longitude,
        hopCount: 0,
        timestamp: DateTime.now().toIso8601String(),
        deliveryStatus: statusLabel,
        sendDurationText: elapsedText,
        isArchived: false,
      );

      _seenIds.add(msgId);
      if (overrideText == null) _msgInputController.clear();
      _allMessages.insert(0, storedMsg);
      _pruneExpiredMessages();
      await _persistMessagesAndRetention();
      if (mounted) {
        setState(() {
          _lastSendTimeLabel = 'Sent in $elapsedText';
        });
      }
    } catch (e) {
      stopwatch.stop();
      _log('Send error: $e');
      if (mounted) {
        setState(() {
          _lastSendTimeLabel =
              'Failed (${(stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(2)}s)';
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  _TagItem _tagFor(String name) {
    for (final item in _allTags) {
      if (item.name.toLowerCase() == name.toLowerCase()) return item;
    }
    return _defaultTags.first;
  }

  Color _statusColor(String status) {
    final lower = status.toLowerCase();
    if (lower.contains('received') || lower.contains('sent')) {
      return const Color(0xFF30D158);
    }
    if (lower.contains('queued')) {
      return const Color(0xFFFBBF24);
    }
    if (lower.contains('failed')) {
      return const Color(0xFFFF453A);
    }
    return const Color(0xFF38BDF8);
  }

  Widget _buildTypographicEntryCard(
    SosMessage item,
    double scale, {
    bool allowArchiveSelection = false,
    bool showMessageSelection = false,
    int repeatCount = 1,
  }) {
    final tagInfo = _tagFor(item.category);
    final isMine = item.senderNode == _displayIdentity;
    final isAlert = item.isAlertItem;
    final isSelected = allowArchiveSelection
        ? _selectedArchiveIds.contains(item.messageId)
        : _selectedMessageIds.contains(item.messageId);
    final tagColor = tagInfo.color;
    final surfaceColor = isSelected
        ? Color.alphaBlend(tagColor.withAlpha(48), const Color(0xFF0E131F))
        : Color.alphaBlend(tagColor.withAlpha(20), const Color(0xFF0E131F));
    final gpsText = (item.lat != null && item.lng != null)
        ? '${item.lat!.toStringAsFixed(5)}, ${item.lng!.toStringAsFixed(5)}'
        : null;

    final tagPrefix = '[${item.category}] ';
    final rawCleanText = item.text.startsWith(tagPrefix)
        ? item.text.substring(tagPrefix.length).trim()
        : item.text;

    final locMarkerIndex = rawCleanText.indexOf(' • Location:');
    final bodyText = locMarkerIndex >= 0
        ? rawCleanText.substring(0, locMarkerIndex).trim()
        : rawCleanText;
    final inlineLocText = locMarkerIndex >= 0
        ? rawCleanText.substring(locMarkerIndex + 3).trim()
        : null;

    final peerName = isMine ? (item.targetNode ?? 'Mesh') : item.senderNode;
    final statusCol = _statusColor(item.deliveryStatus);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? tagColor : tagColor.withAlpha(110),
          width: isSelected ? 1.6 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (allowArchiveSelection || showMessageSelection) ...[
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () {
                    if (allowArchiveSelection) {
                      _toggleSelectArchiveMessage(item.messageId);
                    } else {
                      _toggleSelectMessage(item.messageId);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Icon(
                      isSelected
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      size: 18,
                      color: isSelected ? tagColor : Colors.white54,
                    ),
                  ),
                ),
              ],
              Icon(
                isAlert ? Icons.warning_amber_rounded : tagInfo.icon,
                size: 16,
                color: tagColor,
              ),
              const SizedBox(width: 6),
              Text(
                item.category.toUpperCase(),
                style: TextStyle(
                  fontSize: 12 * scale,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: tagColor,
                ),
              ),
              if (repeatCount > 1) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tagColor.withAlpha(38),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '×$repeatCount',
                    style: TextStyle(
                      fontSize: 11 * scale,
                      fontWeight: FontWeight.bold,
                      color: tagColor,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Text(
                item.shortTimeLabel,
                style: TextStyle(
                  fontSize: 12 * scale,
                  fontStyle: FontStyle.italic,
                  color: Colors.white60,
                ),
              ),
              const SizedBox(width: 8),
              if (item.isArchived) ...[
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () =>
                      _toggleArchiveItem(item.messageId, archive: false),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      Icons.unarchive_rounded,
                      size: 18,
                      color: Color(0xFF38BDF8),
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () async {
                    _selectedArchiveIds
                      ..clear()
                      ..add(item.messageId);
                    await _deleteSelectedArchiveMessages();
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: Color(0xFFFF453A),
                    ),
                  ),
                ),
              ] else ...[
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () =>
                      _toggleArchiveItem(item.messageId, archive: true),
                  child: const Icon(
                    Icons.archive_outlined,
                    size: 17,
                    color: Colors.white60,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            bodyText,
            softWrap: true,
            style: TextStyle(
              fontSize: 14 * scale,
              fontWeight: FontWeight.w600,
              height: 1.35,
              color: Colors.white.withAlpha(242),
            ),
          ),
          if (gpsText != null || inlineLocText != null) ...[
            const SizedBox(height: 5),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'GPS: ',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF38BDF8),
                    ),
                  ),
                  TextSpan(
                    text: gpsText ?? inlineLocText!,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF7DD3FC),
                    ),
                  ),
                ],
              ),
              softWrap: true,
              style: TextStyle(fontSize: 12 * scale),
            ),
          ],
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: isMine ? 'Sent to ' : 'From ',
                  style: const TextStyle(
                    fontStyle: FontStyle.italic,
                    color: Colors.white60,
                  ),
                ),
                TextSpan(
                  text: peerName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFBBF24),
                  ),
                ),
                const TextSpan(
                  text: ' • ',
                  style: TextStyle(color: Colors.white38),
                ),
                TextSpan(
                  text: item.deliveryStatus,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontStyle: FontStyle.italic,
                    color: statusCol,
                  ),
                ),
              ],
            ),
            softWrap: true,
            style: TextStyle(fontSize: 11.5 * scale),
          ),
        ],
      ),
    );
  }

  Widget _buildLiquidResetButton(double scale) {
    return AnimatedBuilder(
      animation: _liquidAnimController,
      builder: (context, _) {
        final fillFactor = _resettingMesh
            ? (0.35 + 0.65 * _liquidAnimController.value)
            : 0.0;
        return GestureDetector(
          onTapDown: (_) {
            if (!_resettingMesh) {
              _liquidAnimController.animateTo(
                1.0,
                duration: const Duration(milliseconds: 220),
              );
            }
          },
          onTapCancel: () {
            if (!_resettingMesh) _liquidAnimController.reverse();
          },
          onTapUp: (_) {
            if (!_resettingMesh) {
              Future<void>.delayed(const Duration(milliseconds: 160), () {
                if (mounted && !_resettingMesh) {
                  _liquidAnimController.reverse();
                }
              });
            }
          },
          onTap: _resettingMesh ? null : _resetAndStartMesh,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1A090B),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFFF453A).withAlpha(140),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF3B30).withAlpha(85),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  if (_resettingMesh || _liquidAnimController.value > 0)
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: _resettingMesh
                              ? fillFactor
                              : _liquidAnimController.value,
                          widthFactor: 1.0,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [Color(0xFFFF2D20), Color(0xFFFF6A00)],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    child: Row(
                      children: [
                        _resettingMesh
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.sync_rounded,
                                size: 26,
                                color: Colors.white,
                              ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _resettingMesh
                                    ? 'Resetting Mesh...'
                                    : 'Reset & Restart Mesh',
                                style: TextStyle(
                                  fontSize: 15 * scale,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                _resetTimeLabel ??
                                    'Clears mesh links and restarts network',
                                style: TextStyle(
                                  fontSize: 12 * scale,
                                  color: Colors.white.withAlpha(225),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmergencyTab(double scale, double bottomInset) {
    final activeTag = _tagFor(_selectedTag);
    final isDirectSelected = _selectedTargetPeerId != null;
    final directPeerName = isDirectSelected
        ? (_connectedPeers[_selectedTargetPeerId] ?? 'Connected Peer')
        : 'None (Mesh)';
    final tiles = _homeScreenTiles;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(12, 4, 12, 10 + bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Column(
              children: [
                GestureDetector(
                  onTap: _sending
                      ? null
                      : () => _sendNow(
                          attachLocation:
                              activeTag.isLocation || activeTag.name == 'SOS',
                          forceMeshBroadcast: true,
                        ),
                  child: Container(
                    width: 148,
                    height: 148,
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: activeTag.color.withAlpha(24),
                      border: Border.all(
                        color: activeTag.color.withAlpha(155),
                        width: 2.5,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            activeTag.color,
                            activeTag.color.withAlpha(200),
                            const Color(0xFF1A0709),
                          ],
                          stops: const [0.0, 0.65, 1.0],
                        ),
                        border: Border.all(
                          color: activeTag.color.withAlpha(220),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: activeTag.color.withAlpha(115),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: _sending
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Sending...',
                                    style: TextStyle(
                                      fontSize: 11.5 * scale,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    activeTag.icon,
                                    size: 21,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    activeTag.name,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 19 * scale,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'Broadcast Mesh',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 10.5 * scale,
                                      color: Colors.white.withAlpha(225),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
                if (_lastSendTimeLabel != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _lastSendTimeLabel!,
                    style: TextStyle(
                      fontSize: 11.5 * scale,
                      color: const Color(0xFF38BDF8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF101624),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _meshActive
                          ? const Color(0xFF30D158)
                          : Colors.amber,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '${_connectedPeers.length} Connected',
                    style: TextStyle(
                      fontSize: 12.5 * scale,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(width: 1, height: 14, color: Colors.white24),
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.wifi_off_rounded,
                    size: 14,
                    color: Color(0xFFFF453A),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Offline Mode',
                    style: TextStyle(
                      fontSize: 12.5 * scale,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: tiles.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 1.45,
            ),
            itemBuilder: (_, idx) {
              final tag = tiles[idx];
              final selected = _selectedTag == tag.name;
              final editableSlotIdx = idx >= 2 ? idx - 2 : -1;

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _selectedTag = tag.name),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? tag.color.withAlpha(32)
                        : const Color(0xFF0E131F),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? tag.color : Colors.white12,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(tag.icon, size: 19, color: tag.color),
                            const SizedBox(height: 2),
                            Text(
                              tag.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5 * scale,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              tag.defaultValue != null &&
                                      tag.defaultValue!.isNotEmpty
                                  ? tag.defaultValue!
                                  : tag.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10 * scale,
                                color: tag.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (editableSlotIdx >= 0)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => _openSlotTagPicker(editableSlotIdx),
                            child: const Padding(
                              padding: EdgeInsets.all(2),
                              child: Icon(
                                Icons.swap_horiz_rounded,
                                size: 14,
                                color: Colors.white54,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _openDirectDeviceMenu,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                gradient: isDirectSelected
                    ? const LinearGradient(
                        colors: [Color(0xFF142B4D), Color(0xFF0B172B)],
                      )
                    : const LinearGradient(
                        colors: [Color(0xFF121A2E), Color(0xFF0C111E)],
                      ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDirectSelected
                      ? const Color(0xFF38BDF8)
                      : Colors.white12,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: isDirectSelected
                          ? const Color(0xFF0284C7).withAlpha(65)
                          : const Color(0xFF1A2338),
                    ),
                    child: Icon(
                      Icons.smartphone_rounded,
                      size: 20,
                      color: isDirectSelected
                          ? const Color(0xFF38BDF8)
                          : Colors.white70,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Direct Device',
                          style: TextStyle(
                            fontSize: 13.5 * scale,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          isDirectSelected
                              ? 'Target: $directPeerName'
                              : 'Tap to choose peer (${_connectedPeers.length} available)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5 * scale,
                            color: isDirectSelected
                                ? const Color(0xFF38BDF8)
                                : Colors.white54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isDirectSelected) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _selectedTargetPeerId = null),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: Colors.white60,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _msgInputController,
                  minLines: 5,
                  maxLines: 7,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  style: TextStyle(fontSize: 14 * scale, height: 1.35),
                  decoration: InputDecoration(
                    hintText:
                        activeTag.defaultValue != null &&
                            activeTag.defaultValue!.isNotEmpty
                        ? 'Default "${activeTag.name}": ${activeTag.defaultValue} (add custom text...)'
                        : (activeTag.isMedical
                              ? 'Optional note with personal/medical details...'
                              : 'Write custom message or emergency details...'),
                    hintStyle: TextStyle(
                      fontSize: 13 * scale,
                      color: Colors.white38,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF06080E),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
                if (isDirectSelected) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            backgroundColor: const Color(0xFF0284C7),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _sending
                              ? null
                              : () => _sendNow(
                                  attachLocation: false,
                                  forceMeshBroadcast: false,
                                ),
                          icon: const Icon(Icons.send_rounded, size: 18),
                          label: Text(
                            'Send Direct',
                            style: TextStyle(
                              fontSize: 13 * scale,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white24),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _sending
                              ? null
                              : () => _sendNow(
                                  attachLocation: true,
                                  forceMeshBroadcast: false,
                                ),
                          icon: const Icon(Icons.location_on_rounded, size: 18),
                          label: Text(
                            'Send Location',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5 * scale,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesSectionTab(double scale, double bottomInset) {
    final baseList = _messagesSubTab == 1
        ? _activeAlertsList
        : _activeMessagesList;
    final validFilters = _availableFilterTags;
    _selectedFilterTags.removeWhere(
      (sel) => !validFilters.any((v) => v.toLowerCase() == sel.toLowerCase()),
    );

    final filtered = _selectedFilterTags.isEmpty
        ? baseList
        : baseList
              .where(
                (m) => _selectedFilterTags.any(
                  (f) => f.toLowerCase() == m.category.toLowerCase(),
                ),
              )
              .toList(growable: false);

    final Map<String, List<SosMessage>> byTag = {};
    for (final m in filtered) {
      byTag.putIfAbsent(m.category, () => []).add(m);
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(12, 10, 12, 16 + bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E131F),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => setState(() => _messagesSubTab = 1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: _messagesSubTab == 1
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFFFF453A),
                                        Color(0xFFD70015),
                                      ],
                                    )
                                  : null,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.notifications_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Alerts',
                                  style: TextStyle(
                                    fontSize: 12.5 * scale,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black38,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${_activeAlertsList.length}',
                                    style: TextStyle(
                                      fontSize: 11 * scale,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => setState(() => _messagesSubTab = 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: _messagesSubTab == 0
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFF38BDF8),
                                        Color(0xFF0284C7),
                                      ],
                                    )
                                  : null,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.chat_bubble_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Messages',
                                  style: TextStyle(
                                    fontSize: 12.5 * scale,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black38,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${_activeMessagesList.length}',
                                    style: TextStyle(
                                      fontSize: 11 * scale,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: _selectedFilterTags.isNotEmpty
                      ? const Color(0xFF14243B)
                      : const Color(0xFF0E131F),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _selectedFilterTags.isNotEmpty
                        ? const Color(0xFF38BDF8)
                        : Colors.white12,
                  ),
                ),
                child: IconButton(
                  tooltip: 'Filter Tags',
                  icon: Icon(
                    Icons.filter_list_rounded,
                    size: 20,
                    color: _selectedFilterTags.isNotEmpty
                        ? const Color(0xFF38BDF8)
                        : Colors.white70,
                  ),
                  onPressed: _openFilterMenu,
                ),
              ),
            ],
          ),
          if (_selectedFilterTags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Filtered by: ${_selectedFilterTags.join(', ')}',
              style: TextStyle(
                fontSize: 12 * scale,
                color: const Color(0xFF38BDF8),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton.icon(
                onPressed: filtered.isEmpty
                    ? null
                    : () {
                        setState(() {
                          final allVisibleSelected = filtered.every(
                            (m) => _selectedMessageIds.contains(m.messageId),
                          );
                          if (allVisibleSelected) {
                            _selectedMessageIds.removeAll(
                              filtered.map((m) => m.messageId),
                            );
                          } else {
                            _selectedMessageIds.addAll(
                              filtered.map((m) => m.messageId),
                            );
                          }
                        });
                      },
                icon: const Icon(Icons.checklist_rounded, size: 17),
                label: Text(
                  filtered.isNotEmpty &&
                          filtered.every(
                            (m) => _selectedMessageIds.contains(m.messageId),
                          )
                      ? 'Clear Sel'
                      : 'Select All',
                  style: TextStyle(fontSize: 12 * scale),
                ),
              ),
              TextButton.icon(
                onPressed: baseList.isEmpty
                    ? null
                    : () => _openSelectCategoryArchiveSheet(baseList),
                icon: const Icon(Icons.category_rounded, size: 17),
                label: Text(
                  'By Category',
                  style: TextStyle(fontSize: 12 * scale),
                ),
              ),
              const Spacer(),
              if (_selectedMessageIds.isNotEmpty)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                  onPressed: () => _archiveMessageIds(_selectedMessageIds),
                  icon: const Icon(Icons.archive_rounded, size: 16),
                  label: Text(
                    'Archive (${_selectedMessageIds.length})',
                    style: TextStyle(
                      fontSize: 12 * scale,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (byTag.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 44),
              child: Column(
                children: [
                  const Icon(
                    Icons.forum_outlined,
                    size: 48,
                    color: Colors.white24,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _messagesSubTab == 1 ? 'No alerts yet' : 'No messages yet',
                    style: TextStyle(
                      fontSize: 13.5 * scale,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
            )
          else
            ...byTag.entries.map(
              (group) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      '${group.key} (${group.value.length})',
                      style: TextStyle(
                        fontSize: 13 * scale,
                        fontWeight: FontWeight.bold,
                        color: _tagFor(group.key).color,
                      ),
                    ),
                  ),
                  ...group.value
                      .fold<List<({SosMessage msg, int count})>>([], (acc, m) {
                        if (acc.isNotEmpty &&
                            acc.last.msg.senderNode == m.senderNode &&
                            acc.last.msg.category == m.category &&
                            acc.last.msg.text == m.text) {
                          final last = acc.removeLast();
                          acc.add((msg: last.msg, count: last.count + 1));
                        } else {
                          acc.add((msg: m, count: 1));
                        }
                        return acc;
                      })
                      .map(
                        (entry) => _buildTypographicEntryCard(
                          entry.msg,
                          scale,
                          showMessageSelection: true,
                          repeatCount: entry.count,
                        ),
                      ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildArchiveTab(double scale) {
    final groups = _archivedByDate;
    final totalArchived = _archivedMessages.length;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF0E131F),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.archive_rounded,
                    size: 20,
                    color: Color(0xFF38BDF8),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Archive ($totalArchived)',
                      style: TextStyle(
                        fontSize: 15 * scale,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (totalArchived > 0)
                    TextButton(
                      onPressed: _toggleSelectAllArchive,
                      child: Text(
                        _selectedArchiveIds.length == totalArchived
                            ? 'Unselect All'
                            : 'Select All',
                        style: TextStyle(fontSize: 12.5 * scale),
                      ),
                    ),
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(
                      () => _showArchiveRetentionPanel =
                          !_showArchiveRetentionPanel,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _showArchiveRetentionPanel
                            ? const Color(0xFF14243B)
                            : const Color(0xFF161E31),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white12),
                      ),
                      child: const Icon(
                        Icons.access_time_rounded,
                        size: 16,
                        color: Color(0xFF38BDF8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _openFilterMenu,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _selectedFilterTags.isNotEmpty
                            ? const Color(0xFF14243B)
                            : const Color(0xFF161E31),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _selectedFilterTags.isNotEmpty
                              ? const Color(0xFF38BDF8)
                              : Colors.white12,
                        ),
                      ),
                      child: Icon(
                        Icons.filter_list_rounded,
                        size: 16,
                        color: _selectedFilterTags.isNotEmpty
                            ? const Color(0xFF38BDF8)
                            : Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
              if (_showArchiveRetentionPanel) ...[
                const SizedBox(height: 6),
                const Divider(height: 1, color: Colors.white12),
                const SizedBox(height: 6),
                Text(
                  'Auto-Delete (${_autoDeleteLabel(_autoDeleteDays)})',
                  style: TextStyle(
                    fontSize: 12.5 * scale,
                    color: const Color(0xFF38BDF8),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ..._autoDeleteOptions.map(
                  (days) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(
                      _autoDeleteDays == days
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 18,
                      color: _autoDeleteDays == days
                          ? const Color(0xFF38BDF8)
                          : Colors.white54,
                    ),
                    title: Text(
                      _autoDeleteLabel(days),
                      style: TextStyle(fontSize: 13 * scale),
                    ),
                    onTap: () => _setAutoDeleteDays(days),
                  ),
                ),
              ],
              if (_selectedArchiveIds.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0284C7),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _unarchiveSelectedMessages,
                        icon: const Icon(Icons.unarchive_rounded, size: 17),
                        label: Text(
                          'Unarchive (${_selectedArchiveIds.length})',
                          style: TextStyle(
                            fontSize: 12.5 * scale,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF3B30),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _deleteSelectedArchiveMessages,
                        icon: const Icon(
                          Icons.delete_forever_rounded,
                          size: 17,
                        ),
                        label: Text(
                          'Delete (${_selectedArchiveIds.length})',
                          style: TextStyle(
                            fontSize: 12.5 * scale,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (groups.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                'No archived messages.',
                style: TextStyle(color: Colors.white54, fontSize: 13.5 * scale),
              ),
            ),
          )
        else
          ...groups.entries.map((entry) {
            final filteredItems = _selectedFilterTags.isEmpty
                ? entry.value
                : entry.value
                      .where(
                        (m) => _selectedFilterTags.any(
                          (f) => f.toLowerCase() == m.category.toLowerCase(),
                        ),
                      )
                      .toList();
            if (filteredItems.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'Date: ${entry.key} (${filteredItems.length})',
                    style: TextStyle(
                      fontSize: 13 * scale,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF38BDF8),
                    ),
                  ),
                ),
                ...filteredItems.map(
                  (item) => _buildTypographicEntryCard(
                    item,
                    scale,
                    allowArchiveSelection: true,
                  ),
                ),
              ],
            );
          }),
      ],
    );
  }

  Widget _buildSettingsTab(double scale, double bottomInset) {
    final activeHops = _computeDynamicMaxHops(isAlert: true);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(14, 12, 14, 18 + bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: _onOwnerTogglePressed,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0E2A5C), Color(0xFF09162E)],
                ),
                border: Border.all(
                  color: const Color(0xFF38BDF8).withAlpha(110),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF22D3EE),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      size: 26,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Owner',
                          style: TextStyle(
                            fontSize: 16 * scale,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Manage your identity & details',
                          style: TextStyle(
                            fontSize: 12.5 * scale,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _showOwnerEditor
                        ? Icons.expand_less_rounded
                        : Icons.chevron_right_rounded,
                    color: Colors.white70,
                  ),
                ],
              ),
            ),
          ),
          if (_showOwnerEditor) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF0E131F),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _deviceNameController,
                    decoration: InputDecoration(
                      labelText: 'Device Name',
                      filled: true,
                      fillColor: const Color(0xFF06080E),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _medNameController,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      filled: true,
                      fillColor: const Color(0xFF06080E),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _medPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      filled: true,
                      fillColor: const Color(0xFF06080E),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _medParentPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Parent / Guardian Phone',
                      filled: true,
                      fillColor: const Color(0xFF06080E),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _medAddressController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Address',
                      filled: true,
                      fillColor: const Color(0xFF06080E),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _medIdNameController,
                          decoration: InputDecoration(
                            labelText: 'ID Name',
                            filled: true,
                            fillColor: const Color(0xFF06080E),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _medIdNumberController,
                          decoration: InputDecoration(
                            labelText: 'ID Number',
                            filled: true,
                            fillColor: const Color(0xFF06080E),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _extraLabelController,
                    decoration: InputDecoration(
                      labelText: 'Extra Detail Label',
                      filled: true,
                      fillColor: const Color(0xFF06080E),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _extraValueController,
                          decoration: InputDecoration(
                            labelText: 'Extra Detail Value',
                            filled: true,
                            fillColor: const Color(0xFF06080E),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _addExtraPersonalDetail,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                  if (_extraDetails.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    ...List.generate(_extraDetails.length, (i) {
                      final d = _extraDetails[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(d.label),
                        subtitle: Text(d.value),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Color(0xFFFF453A),
                          ),
                          onPressed: () => _removeExtraPersonalDetail(i),
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _saveOwnerAndPersonalDetails,
                          icon: const Icon(Icons.save_rounded, size: 18),
                          label: const Text('Save Details'),
                        ),
                      ),
                      if (_hasPersonalDetails) ...[
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFFF453A),
                            side: const BorderSide(color: Color(0xFFFF453A)),
                          ),
                          onPressed: _deletePersonalDetails,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                          label: const Text('Delete'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              setState(() {
                _showGuardianEditor = !_showGuardianEditor;
                _guardianNameController.text = _guardianName;
                _guardianPhoneController.text = _guardianPhone;
                _showOwnerEditor = false;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [Color(0xFF4C1D95), Color(0xFF2E1065)],
                ),
                border: Border.all(
                  color: const Color(0xFFA78BFA).withAlpha(110),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: const Color(0xFF7C3AED),
                    ),
                    child: const Icon(
                      Icons.group_rounded,
                      size: 24,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Guardian',
                          style: TextStyle(
                            fontSize: 16 * scale,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          _guardianName.isNotEmpty || _guardianPhone.isNotEmpty
                              ? _guardianSummary
                              : 'Emergency contact (no PIN)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5 * scale,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_guardianName.isNotEmpty || _guardianPhone.isNotEmpty)
                    const Padding(
                      padding: EdgeInsets.only(right: 6),
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 20,
                        color: Color(0xFF30D158),
                      ),
                    ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white70,
                  ),
                ],
              ),
            ),
          ),
          if (_showGuardianEditor) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF0E131F),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _guardianNameController,
                    decoration: InputDecoration(
                      labelText: 'Guardian Name',
                      filled: true,
                      fillColor: const Color(0xFF06080E),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _guardianPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Guardian Phone Number',
                      filled: true,
                      fillColor: const Color(0xFF06080E),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _saveSingleGuardianNoPin,
                          child: const Text('Save Guardian'),
                        ),
                      ),
                      if (_guardianName.isNotEmpty ||
                          _guardianPhone.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _clearSingleGuardianNoPin,
                          child: const Text('Remove'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: _openTagManagerSheet,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0E2A47), Color(0xFF0A182E)],
                ),
                border: Border.all(
                  color: const Color(0xFF38BDF8).withAlpha(110),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: const Color(0xFF0284C7),
                    ),
                    child: const Icon(
                      Icons.style_rounded,
                      size: 24,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tag Routing & Manager',
                          style: TextStyle(
                            fontSize: 16 * scale,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${_allTags.length} tags • Tap to manage alerts & messages',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5 * scale,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white70,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: const Color(0xFFFF3B30).withAlpha(32),
                      ),
                      child: const Icon(
                        Icons.notifications_active_rounded,
                        size: 20,
                        color: Color(0xFFFF453A),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notifications',
                            style: TextStyle(
                              fontSize: 14.5 * scale,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Choose what triggers alerts',
                            style: TextStyle(
                              fontSize: 11.5 * scale,
                              color: Colors.white54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF06080E),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _notifMode,
                          dropdownColor: const Color(0xFF0E131F),
                          style: TextStyle(
                            fontSize: 12.5 * scale,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF38BDF8),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'both',
                              child: Text('Both'),
                            ),
                            DropdownMenuItem(
                              value: 'alerts',
                              child: Text('Alerts'),
                            ),
                            DropdownMenuItem(
                              value: 'messages',
                              child: Text('Messages'),
                            ),
                            DropdownMenuItem(value: 'off', child: Text('Off')),
                          ],
                          onChanged: (val) {
                            if (val != null) _setNotifMode(val);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 16, color: Colors.white10),
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: const Color(0xFF30D158).withAlpha(32),
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        size: 20,
                        color: Color(0xFF30D158),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Run in Background',
                            style: TextStyle(
                              fontSize: 14.5 * scale,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Keep mesh active when minimized',
                            style: TextStyle(
                              fontSize: 11.5 * scale,
                              color: Colors.white54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _backgroundModeEnabled,
                      onChanged: _setBackgroundMode,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.settings_rounded,
                size: 16,
                color: Colors.white60,
              ),
              const SizedBox(width: 6),
              Text(
                'Advanced Options',
                style: TextStyle(
                  fontSize: 13.5 * scale,
                  fontWeight: FontWeight.bold,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131F),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: const Color(0xFF14243B),
                  ),
                  child: const Icon(
                    Icons.memory_rounded,
                    size: 22,
                    color: Color(0xFF38BDF8),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Unlock Tech Mode',
                        style: TextStyle(
                          fontSize: 14.5 * scale,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'Enable technical access',
                        style: TextStyle(
                          fontSize: 12 * scale,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _technicalMode,
                  onChanged: (_) => _onModeTogglePressed(),
                ),
              ],
            ),
          ),
          if (_technicalMode) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0E131F),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Tech Diagnostics',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13 * scale,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'SDK $_androidSdk • Hops: $activeHops • Dupes: $_duplicatesDropped',
                        style: TextStyle(
                          fontSize: 11.5 * scale,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 120,
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _consoleLogs.length.clamp(0, 14),
                      itemBuilder: (_, i) => Text(
                        _consoleLogs[i],
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10.5,
                          color: Color(0xFF00FF66),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          _buildLiquidResetButton(scale),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final scale = width < 360 ? 0.96 : (width > 440 ? 1.05 : 1.0);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: const Color(0xFF06080E),
        titleSpacing: 12,
        leadingWidth: 48,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/icon/app_icon.png',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: const Color(0xFF141928),
                child: const Icon(
                  Icons.shield_rounded,
                  color: Color(0xFFFF3B30),
                  size: 20,
                ),
              ),
            ),
          ),
        ),
        title: Text(
          'Offline SOS',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 19 * scale,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Reset Mesh',
            icon: RotationTransition(
              turns: _reloadAnimController,
              child: const Icon(
                Icons.restart_alt_rounded,
                size: 22,
                color: Color(0xFF38BDF8),
              ),
            ),
            onPressed: _onReloadPressed,
          ),
        ],
      ),
      body: _bottomTabIndex == 0
          ? _buildEmergencyTab(scale, media.viewInsets.bottom)
          : _bottomTabIndex == 1
          ? _buildMessagesSectionTab(scale, media.viewInsets.bottom)
          : _bottomTabIndex == 2
          ? _buildArchiveTab(scale)
          : _buildSettingsTab(scale, media.viewInsets.bottom),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _bottomTabIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF090C15),
        selectedItemColor: const Color(0xFFFF3B30),
        unselectedItemColor: Colors.white54,
        selectedFontSize: 11.5 * scale,
        unselectedFontSize: 11 * scale,
        onTap: (idx) => setState(() => _bottomTabIndex = idx),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.sos_rounded),
            label: 'Emergency',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_rounded),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.archive_rounded),
            label: 'Archive',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
