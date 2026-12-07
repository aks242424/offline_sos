import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/models/sos_message.dart';
import 'core/models/tag_models.dart';
import 'core/network/mesh_history_sync.dart';
import 'core/network/mesh_router.dart';
import 'core/network/nearby_mesh_service.dart';
import 'core/services/mesh_foreground_service.dart';
import 'core/services/mesh_location_service.dart';
import 'core/services/mesh_notification_service.dart';
import 'core/storage/diagnostic_event_repository.dart';
import 'core/storage/mesh_storage_repository.dart';
import 'core/storage/prefs_settings_repository.dart';
import 'core/ui/mesh_theme.dart';
import 'core/utils/display_formatters.dart';
import 'features/archive/archive_tab.dart';
import 'features/diagnostics/mesh_diagnostics_screen.dart';
import 'features/emergency/emergency_tab.dart';
import 'features/identity/identity_sheets.dart';
import 'features/identity/identity_tab.dart';
import 'features/messages/message_entry_card.dart';
import 'features/messages/messages_tab.dart';
import 'features/settings/settings_tab.dart';

enum _MissedHistoryChoice { alertsOnly, chatsOnly, both, nothing }

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OfflineSosApp());
}

class OfflineSosApp extends StatefulWidget {
  const OfflineSosApp({super.key});

  @override
  State<OfflineSosApp> createState() => _OfflineSosAppState();
}

class _OfflineSosAppState extends State<OfflineSosApp> {
  static const String _prefThemeMode = 'offline_sos_theme_mode_v1';
  ThemeMode _themeMode = ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSavedTheme());
  }

  Future<void> _loadSavedTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefThemeMode);
    if (!mounted) return;
    if (saved == 'light') {
      setState(() => _themeMode = ThemeMode.light);
    } else if (saved == 'dark') {
      setState(() => _themeMode = ThemeMode.dark);
    }
  }

  Future<void> _toggleTheme() async {
    final next = _themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    setState(() => _themeMode = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefThemeMode,
      next == ThemeMode.light ? 'light' : 'dark',
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Offline SOS',
      debugShowCheckedModeBanner: false,
      theme: OfflineSosTheme.light,
      darkTheme: OfflineSosTheme.dark,
      themeMode: _themeMode,
      themeAnimationDuration: const Duration(milliseconds: 240),
      themeAnimationCurve: Curves.easeInOut,
      home: MeshHomeScreen(
        isDark: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class MeshHomeScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback onToggleTheme;

  const MeshHomeScreen({
    super.key,
    required this.isDark,
    required this.onToggleTheme,
  });

  @override
  State<MeshHomeScreen> createState() => _MeshHomeScreenState();
}

class _MeshHomeScreenState extends State<MeshHomeScreen>
    with WidgetsBindingObserver {
  static const String _prefTextScale = 'offline_sos_text_scale_v20';
  static const String _prefAvatarIndex = 'offline_sos_avatar_idx_v1';
  static const String _prefCorePermissionIntroShown =
      'offline_sos_core_permission_intro_v1';
  static const String _prefSettingsReminderShown =
      'offline_sos_settings_reminder_v1';
  static const List<int> _retentionOptions = [3, 7, 15, 30, 0];

  static const List<String> _securityQuestions = [
    'What is your favorite food?',
    'What city were you born in?',
    'What was your childhood nickname?',
    'What is your favorite color?',
  ];

  static const List<Color> _customTagPalette = [
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF97316),
    Color(0xFF3B82F6),
    Color(0xFFEF4444),
    Color(0xFF14B8A6),
  ];

  static const List<MeshTagItem> _builtInTags = [
    MeshTagItem(
      name: 'SOS',
      subtitle: 'Critical Alert',
      defaultValue: 'EMERGENCY SOS: Need immediate help!',
      icon: Icons.warning_amber_rounded,
      color: Color(0xFFFF512F),
      isFixed: true,
      sendAsAlert: true,
      isLocation: true,
      presetMessages: [
        'EMERGENCY SOS: Need immediate help!',
        'Critical danger here — send rescue immediately!',
        'SOS! Stranded without signal, urgent extraction needed.',
      ],
    ),
    MeshTagItem(
      name: 'Medical',
      subtitle: 'Injury / Med ID',
      defaultValue: 'Medical emergency — see attached health details',
      icon: Icons.medical_services_rounded,
      color: Color(0xFFE11D48),
      isFixed: true,
      sendAsAlert: true,
      isMedical: true,
      presetMessages: [
        'Medical emergency — see attached health details',
        'Serious injury reported — need first aid or paramedic.',
        'Urgent medication or medical supplies needed here.',
      ],
    ),
    MeshTagItem(
      name: 'Trapped',
      subtitle: 'Need Rescue',
      defaultValue: 'Trapped or blocked — need rescue at this location',
      icon: Icons.crisis_alert_rounded,
      color: Color(0xFFF59E0B),
      sendAsAlert: true,
      isLocation: true,
      presetMessages: [
        'Trapped or blocked — need rescue at this location',
        'Pinned under debris / inside building — cannot exit.',
        'Road blocked / stranded — rescue assistance needed.',
      ],
    ),
    MeshTagItem(
      name: 'Supplies',
      subtitle: 'Water / Food',
      defaultValue: 'Need drinking water, food, or essential supplies',
      icon: Icons.water_drop_rounded,
      color: Color(0xFF06B6D4),
      sendAsAlert: true,
      presetMessages: [
        'Need drinking water, food, or essential supplies',
        'Out of clean water and dry rations at this spot.',
        'Need blankets, flashlight batteries, or first-aid kit.',
      ],
    ),
    MeshTagItem(
      name: 'Location',
      subtitle: 'GPS Check-In',
      defaultValue: 'Sharing my current GPS coordinates',
      icon: Icons.location_on_rounded,
      color: Color(0xFF22C55E),
      sendAsAlert: true,
      isLocation: true,
      presetMessages: [
        'Sharing my current GPS coordinates',
        'Moving toward the main road — sharing live position.',
        'Waiting at pinned coordinates — area is clear so far.',
      ],
    ),
    MeshTagItem(
      name: 'Safe',
      subtitle: 'I Am Safe',
      defaultValue: 'Checked in — I am safe and accounted for',
      icon: Icons.verified_user_rounded,
      color: Color(0xFF3B82F6),
      sendAsAlert: true,
      presetMessages: [
        'Checked in — I am safe and accounted for',
        'Reached safety with family — no injuries reported.',
        'Situation stable here — standing by on mesh.',
      ],
    ),
    MeshTagItem(
      name: 'Hazard',
      subtitle: 'Fire / Flood',
      defaultValue: 'Hazard nearby — avoid this area',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFEA580C),
      sendAsAlert: true,
      isLocation: true,
      presetMessages: [
        'Hazard nearby — avoid this area',
        'Fire, smoke, or downed power line ahead — stay clear!',
        'Rising floodwater / landslide risk — use alternate route.',
      ],
    ),
    MeshTagItem(
      name: 'Shelter',
      subtitle: 'Safe Zone',
      defaultValue: 'At safe shelter / assembly point',
      icon: Icons.night_shelter_rounded,
      color: Color(0xFF14B8A6),
      sendAsAlert: true,
      isLocation: true,
      presetMessages: [
        'At safe shelter / assembly point',
        'Shelter open here with dry space and power.',
        'Heading to nearest community shelter or relief camp.',
      ],
    ),
    MeshTagItem(
      name: 'Help',
      subtitle: 'Urgent Aid',
      defaultValue: 'Need urgent assistance at my location',
      icon: Icons.sos_rounded,
      color: Color(0xFFEAB308),
      sendAsAlert: true,
      presetMessages: [
        'Need urgent assistance at my location',
        'Vehicle stranded / urgent local assistance needed.',
        'Elderly or child needs transport help at this point.',
      ],
    ),
    MeshTagItem(
      name: 'Battery',
      subtitle: 'Low Power',
      defaultValue: 'Battery critical — device may go offline soon',
      icon: Icons.battery_alert_rounded,
      color: Color(0xFFA855F7),
      sendAsAlert: true,
      presetMessages: [
        'Battery critical — device may go offline soon',
        'Switching to low-power mode (<15% battery left).',
        'Conserving phone battery — will check mesh hourly.',
      ],
    ),
    MeshTagItem(
      name: 'Chat',
      subtitle: 'Field Note',
      defaultValue: 'Quick check-in from mesh node',
      icon: Icons.chat_bubble_rounded,
      color: Color(0xFF6366F1),
      sendAsAlert: false,
      presetMessages: [
        'Quick check-in from mesh node',
        'Mesh signal active — anyone nearby online?',
        'Copy that — standing by for further updates.',
      ],
    ),
  ];

  static const List<String> _defaultHomeSlots = [
    'Trapped',
    'Supplies',
    'Location',
    'Safe',
  ];

  final MeshStorageRepository _storageRepository = PrefsMeshStorageRepository();
  final PrefsSettingsRepository _settingsRepository = PrefsSettingsRepository();
  final PrefsDiagnosticEventRepository _diagnosticEventRepository =
      PrefsDiagnosticEventRepository();
  final MeshForegroundService _foregroundService =
      const MeshForegroundService();
  final MeshNotificationService _notificationService =
      MeshNotificationService();
  final MeshLocationService _locationService = const MeshLocationService();
  late final NearbyMeshService _meshService;

  int _mainTab = 0;
  int _messagesSubTab = 1;
  String _selectedTagName = 'SOS';
  bool _sending = false;
  bool _meshActive = false;
  bool _reloading = false;

  String _deviceName = 'OfflineNode';
  String _deviceModel = 'Local Node';
  String _savedDeviceName = '';
  String _fallbackNodeId = 'NODE';

  static const MethodChannel _platformChannel = MethodChannel(
    'com.offlinesos.mesh/platform',
  );

  String? _pinCode;
  String _securityQuestion = _securityQuestions.first;
  String _securityAnswer = '';
  int _pinLockDurationSeconds =
      PrefsSettingsRepository.defaultPinLockDurationSeconds;
  int _pinFailedAttempts = 0;
  int _pinLockedUntilMs = 0;

  String _guardianName = '';
  String _guardianPhone = '';
  String _guardianRelationship = '';

  String _medName = '';
  String _medPhone = '';
  String _medParentPhone = '';
  String _medAddress = '';
  String _medIdName = '';
  String _medIdNumber = '';
  String _medBloodGroup = '';
  String _medAllergies = '';
  String _medConditions = '';
  String _medMedications = '';
  String _medNotes = '';

  double _textScale = 1.0;
  int? _avatarIndex;
  MeshDisplayFormats _displayFormats = MeshDisplayFormats.defaults;
  String _notifMode = 'both';
  bool _backgroundModeEnabled = false;
  bool _bluetoothOn = false;
  bool _locationOn = false;
  bool _bluetoothPermGranted = false;
  bool _locationPermGranted = false;

  int _autoDeleteDays = 7;
  List<String> _editableHomeSlots = List<String>.from(_defaultHomeSlots);
  List<String> _selectedFilterTags = [];
  final Set<String> _selectedMessageIds = {};
  final Set<String> _selectedArchiveIds = {};
  final Set<String> _unreadMessageIds = {};
  final Set<String> _pendingHistoryPeerIds = {};

  final Map<String, String> _connectedPeers = {};
  final Map<String, Set<String>> _syncedIdsPerPeer = {};
  String? _selectedTargetPeerId;
  String? _meshDiagnosticHint;
  final List<DiagnosticEvent> _diagnosticEvents = [];
  Future<void> _diagnosticPersistenceQueue = Future<void>.value();
  bool _diagnosticHistoryLoaded = false;

  final List<SosMessage> _allMessages = [];
  final Set<String> _seenIds = {};
  final Set<String> _deletedIds = {};
  final List<CustomTagEntry> _customTagEntries = [];
  final Map<String, bool> _tagAlertOverrides = {};
  final Map<String, String> _tagDefaultTextOverrides = {};
  final List<ExtraDetailEntry> _extraDetails = [];

  Timer? _syncTimer;
  Timer? _archiveSweepTimer;
  Timer? _diagnosticSweepTimer;
  Timer? _meshWatchdogTimer;
  dynamic _lastPosition;
  int _duplicatesDropped = 0;
  bool _appInBackground = false;
  bool _pausedMeshForBackground = false;
  bool _historyPromptOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _meshService = NearbyMeshService(
      onPeerConnected: _handlePeerConnected,
      onPeerDisconnected: _handlePeerDisconnected,
      onBytesReceived: _handleIncomingBytes,
      onLog: _log,
    );
    _initApp();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _appInBackground = true;
      if (!_backgroundModeEnabled && _meshActive) {
        _pausedMeshForBackground = true;
        unawaited(_pauseMeshForBackground());
      }
    } else if (state == AppLifecycleState.resumed) {
      _appInBackground = false;
      if (_pausedMeshForBackground) {
        _pausedMeshForBackground = false;
        unawaited(_resumeMeshFromBackground());
      } else {
        unawaited(_sweepExpiredArchives());
        unawaited(_sweepExpiredDiagnosticEvents());
        if (!_meshActive) {
          unawaited(_requestPermissionsAndStartMesh());
        }
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _syncTimer?.cancel();
    _archiveSweepTimer?.cancel();
    _diagnosticSweepTimer?.cancel();
    _meshWatchdogTimer?.cancel();
    unawaited(_meshService.stopAll());
    super.dispose();
  }

  void _log(String line) {
    debugPrint('[OfflineSOS] $line');
    _diagnosticEvents.insert(
      0,
      DiagnosticEvent(occurredAt: DateTime.now(), message: line),
    );
    _pruneDiagnosticEvents();
    if (_diagnosticHistoryLoaded) _queueDiagnosticEventSave();
  }

  Future<void> _loadDiagnosticEventHistory() async {
    List<DiagnosticEvent> savedEvents = [];
    try {
      savedEvents = await _diagnosticEventRepository.loadRecentEvents();
    } catch (error, stackTrace) {
      debugPrint(
        '[OfflineSOS] Could not load diagnostic event history: $error\n$stackTrace',
      );
    }

    _diagnosticEvents
      ..addAll(savedEvents)
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    _pruneDiagnosticEvents();
    _diagnosticHistoryLoaded = true;
    await _queueDiagnosticEventSave();
    if (mounted) setState(() {});
  }

  void _pruneDiagnosticEvents({DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    final cutoff = currentTime.subtract(
      PrefsDiagnosticEventRepository.retentionPeriod,
    );
    _diagnosticEvents.removeWhere((event) => !event.occurredAt.isAfter(cutoff));
    if (_diagnosticEvents.length >
        PrefsDiagnosticEventRepository.maxStoredEvents) {
      _diagnosticEvents.removeRange(
        PrefsDiagnosticEventRepository.maxStoredEvents,
        _diagnosticEvents.length,
      );
    }
  }

  Future<void> _queueDiagnosticEventWrite(Future<void> Function() operation) {
    final nextWrite = _diagnosticPersistenceQueue.then((_) async {
      try {
        await operation();
      } catch (error, stackTrace) {
        debugPrint(
          '[OfflineSOS] Could not persist diagnostic event history: '
          '$error\n$stackTrace',
        );
      }
    });
    _diagnosticPersistenceQueue = nextWrite;
    return nextWrite;
  }

  Future<void> _queueDiagnosticEventSave() {
    return _queueDiagnosticEventWrite(
      () => _diagnosticEventRepository.saveEvents(
        List<DiagnosticEvent>.from(_diagnosticEvents),
      ),
    );
  }

  Future<void> _sweepExpiredDiagnosticEvents() async {
    if (!_diagnosticHistoryLoaded) return;
    final cutoff = DateTime.now().subtract(
      PrefsDiagnosticEventRepository.retentionPeriod,
    );
    if (!_diagnosticEvents.any((event) => !event.occurredAt.isAfter(cutoff))) {
      return;
    }

    var saved = false;
    await _queueDiagnosticEventWrite(() async {
      final retained = _diagnosticEvents
          .where((event) => event.occurredAt.isAfter(cutoff))
          .toList();
      await _diagnosticEventRepository.saveEvents(retained);
      _diagnosticEvents.removeWhere(
        (event) => !event.occurredAt.isAfter(cutoff),
      );
      saved = true;
    });
    if (saved && mounted) setState(() {});
  }

  List<String> _formattedDiagnosticEvents() => _diagnosticEvents
      .map((event) => event.displayText)
      .toList(growable: false);

  Future<void> _initApp() async {
    await _loadDiagnosticEventHistory();
    await _notificationService.initialize();
    await _loadDeviceName();
    await _loadSavedData();
    await _sweepExpiredArchives();
    await _syncForegroundServiceState();
    await _startMeshWithFirstLaunchPermissionFlow();

    _syncTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      unawaited(_syncQueuedMessagesToPeers());
    });
    _archiveSweepTimer = Timer.periodic(const Duration(minutes: 15), (_) {
      unawaited(_sweepExpiredArchives());
    });
    _diagnosticSweepTimer = Timer.periodic(const Duration(hours: 24), (_) {
      unawaited(_sweepExpiredDiagnosticEvents());
    });
    _meshWatchdogTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      unawaited(_checkMeshWatchdog());
    });
  }

  Future<void> _startMeshWithFirstLaunchPermissionFlow() async {
    if (!Platform.isAndroid) {
      await _requestPermissionsAndStartMesh();
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final alreadyShown = prefs.getBool(_prefCorePermissionIntroShown) ?? false;
    var requestCorePermissions = false;
    if (!alreadyShown) {
      await prefs.setBool(_prefCorePermissionIntroShown, true);
      if (!mounted) return;
      requestCorePermissions =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              icon: const Icon(Icons.bluetooth_searching_rounded),
              title: const Text('Enable nearby-device permissions?'),
              content: const Text(
                'Offline SOS needs Bluetooth, Nearby Devices, and Location '
                'to discover nearby phones. Notifications are optional and '
                'can be enabled later in Settings.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Not now'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Continue'),
                ),
              ],
            ),
          ) ??
          false;
    }

    await _requestPermissionsAndStartMesh(
      requestCorePermissions: requestCorePermissions,
    );
  }

  String _normalizeDeviceName(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^a-zA-Z0-9 _-]'), '').trim();
    if (cleaned.isEmpty) return 'OfflineNode';
    return cleaned.length > 18 ? cleaned.substring(0, 18) : cleaned;
  }

  String _effectiveDisplayName() {
    if (_savedDeviceName.trim().isNotEmpty) {
      return _normalizeDeviceName(_savedDeviceName);
    }
    return _deviceName;
  }

  Future<void> _loadDeviceName() async {
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        final model = a.model.trim();
        final idPart = a.id.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
        final suffix = idPart.length >= 4
            ? idPart.substring(idPart.length - 4)
            : 'NODE';
        _fallbackNodeId = suffix.toUpperCase();
        _deviceModel = model.isNotEmpty ? model : 'Android Device';
        _deviceName = _normalizeDeviceName(
          model.isNotEmpty ? model : 'Android-$suffix',
        );
      } else if (Platform.isIOS) {
        final i = await info.iosInfo;
        final name = i.name.trim();
        _fallbackNodeId = 'IOS';
        _deviceModel = i.model.trim().isNotEmpty ? i.model.trim() : 'iPhone';
        _deviceName = _normalizeDeviceName(name.isNotEmpty ? name : 'iPhone');
      }
    } catch (_) {
      _fallbackNodeId = 'NODE';
      _deviceModel = 'Local Node';
      _deviceName = 'OfflineNode';
    }
  }

  bool _isBuiltInTagName(String tagName) =>
      _builtInTags.any((b) => b.name.toLowerCase() == tagName.toLowerCase());

  List<MeshTagItem> _allAvailableTags() {
    final builtIns = _builtInTags.map((b) {
      final hasOverride = _tagDefaultTextOverrides.containsKey(b.name);
      final overrideText = hasOverride
          ? _tagDefaultTextOverrides[b.name]!
          : null;
      return MeshTagItem(
        name: b.name,
        subtitle: b.subtitle,
        defaultValue: hasOverride
            ? (overrideText!.isEmpty ? null : overrideText)
            : b.defaultValue,
        icon: b.icon,
        color: b.color,
        isFixed: b.isFixed,
        isCustom: b.isCustom,
        isMedical: b.isMedical,
        isLocation: b.isLocation,
        sendAsAlert: b.sendAsAlert,
        presetMessages: b.presetMessages,
      );
    });
    final customItems = List<MeshTagItem>.generate(_customTagEntries.length, (
      i,
    ) {
      final c = _customTagEntries[i];
      final routedAlert = _tagAlertOverrides.containsKey(c.name)
          ? _tagAlertOverrides[c.name]!
          : c.sendAsAlert;
      return MeshTagItem(
        name: c.name,
        subtitle: 'Custom',
        defaultValue: c.value.trim().isEmpty ? null : c.value.trim(),
        icon: Icons.label_important_rounded,
        color: _customTagPalette[i % _customTagPalette.length],
        isCustom: true,
        sendAsAlert: routedAlert,
      );
    });
    return [...builtIns, ...customItems];
  }

  MeshTagItem _tagFor(String name) {
    final all = _allAvailableTags();
    for (final t in all) {
      if (t.name.toLowerCase() == name.toLowerCase()) return t;
    }
    return _builtInTags.last;
  }

  bool _isAlertTag(String tagName) {
    if (_isBuiltInTagName(tagName)) {
      return _tagFor(tagName).sendAsAlert;
    }
    if (_tagAlertOverrides.containsKey(tagName)) {
      return _tagAlertOverrides[tagName]!;
    }
    return _tagFor(tagName).sendAsAlert;
  }

  // Messages sent from Chat/Direct composer always stay in Chat regardless of visual tag.
  // Alerts from SOS Home follow built-in Alert rules or PIN-protected custom tag overrides.
  bool _messageIsAlert(SosMessage m) {
    if (m.isDirect || !m.routeAsAlert) return false;
    if (_isBuiltInTagName(m.category)) {
      return _tagFor(m.category).sendAsAlert;
    }
    if (_tagAlertOverrides.containsKey(m.category)) {
      return _tagAlertOverrides[m.category]!;
    }
    return m.isAlertItem;
  }

  List<MeshTagItem> _emergencyGridTiles() {
    final slots = _editableHomeSlots.length >= 4
        ? _editableHomeSlots.take(4).toList()
        : List<String>.from(_defaultHomeSlots);
    return [
      _tagFor(_builtInTags[0].name),
      _tagFor(_builtInTags[1].name),
      _tagFor(slots[0]),
      _tagFor(slots[1]),
      _tagFor(slots[2]),
      _tagFor(slots[3]),
    ];
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedScale = prefs.getDouble(_prefTextScale) ?? 1.0;

    final settings = await _settingsRepository.loadSettings(
      allowedSecurityQuestions: _securityQuestions,
      defaultHomeSlots: _defaultHomeSlots,
    );

    final storageSnap = await _storageRepository.loadSnapshot(
      defaultRetentionDays: 7,
      allowedRetentionOptions: _retentionOptions,
    );

    if (!mounted) return;
    setState(() {
      _textScale = savedScale.clamp(0.50, 2.00);
      _avatarIndex = prefs.getInt(_prefAvatarIndex);
      _displayFormats = MeshDisplayFormats(
        dateFormat: MeshDisplayFormats.dateFromKey(
          prefs.getString(MeshDisplayFormats.prefDateKey),
        ),
        timeFormat: MeshDisplayFormats.timeFromKey(
          prefs.getString(MeshDisplayFormats.prefTimeKey),
        ),
        locationFormat: MeshDisplayFormats.locationFromKey(
          prefs.getString(MeshDisplayFormats.prefLocationKey),
        ),
      );
      _savedDeviceName = settings.savedDeviceName;
      _pinCode = settings.pinCode;
      _securityQuestion = settings.securityQuestion;
      _securityAnswer = settings.securityAnswer;
      _pinLockDurationSeconds = settings.pinLockDurationSeconds;
      _pinFailedAttempts = settings.pinFailedAttempts;
      _pinLockedUntilMs = settings.pinLockedUntilMs;
      _guardianName = settings.guardianName;
      _guardianPhone = settings.guardianPhone;
      _guardianRelationship = settings.guardianRelationship;
      _medName = settings.medName;
      _medPhone = settings.medPhone;
      _medParentPhone = settings.medParentPhone;
      _medAddress = settings.medAddress;
      _medIdName = settings.medIdName;
      _medIdNumber = settings.medIdNumber;
      _medBloodGroup = settings.medBloodGroup;
      _medAllergies = settings.medAllergies;
      _medConditions = settings.medConditions;
      _medMedications = settings.medMedications;
      _medNotes = settings.medNotes;
      _editableHomeSlots = settings.editableHomeSlots;
      _notifMode = settings.notifMode;
      _backgroundModeEnabled = settings.backgroundModeEnabled;

      _customTagEntries
        ..clear()
        ..addAll(settings.customTagEntries);
      _tagAlertOverrides
        ..clear()
        ..addAll(settings.tagAlertOverrides)
        ..removeWhere((key, _) => _isBuiltInTagName(key));
      _tagDefaultTextOverrides
        ..clear()
        ..addAll(settings.tagDefaultTextOverrides);
      _extraDetails
        ..clear()
        ..addAll(settings.extraDetails);

      final validNames = _allAvailableTags().map((e) => e.name).toSet();
      if (!validNames.contains(_selectedTagName)) {
        _selectedTagName = 'SOS';
      }
      for (int i = 0; i < _editableHomeSlots.length; i++) {
        if (!validNames.contains(_editableHomeSlots[i])) {
          _editableHomeSlots[i] = _defaultHomeSlots[i];
        }
      }

      _autoDeleteDays = storageSnap.autoDeleteDays;
      _deletedIds
        ..clear()
        ..addAll(storageSnap.deletedIds);
      _allMessages
        ..clear()
        ..addAll(storageSnap.messages);
      _seenIds
        ..clear()
        ..addAll(_allMessages.map((m) => m.messageId));
    });
  }

  Future<void> _saveMessages() async {
    await _storageRepository.saveMessagesAndRetention(
      messages: _allMessages,
      autoDeleteDays: _autoDeleteDays,
    );
  }

  Future<void> _permanentlyDeleteMessageIds(Iterable<String> ids) async {
    final targetSet = ids.toSet();
    if (targetSet.isEmpty) return;
    _deletedIds.addAll(targetSet);
    _allMessages.removeWhere((m) => targetSet.contains(m.messageId));
    _selectedMessageIds.removeAll(targetSet);
    _selectedArchiveIds.removeAll(targetSet);
    _unreadMessageIds.removeAll(targetSet);
    if (mounted) setState(() {});
    await _storageRepository.recordTombstonesAndPurge(
      newlyDeletedIds: targetSet,
      remainingMessages: _allMessages,
      autoDeleteDays: _autoDeleteDays,
    );
  }

  Future<void> _sweepExpiredArchives() async {
    if (_autoDeleteDays <= 0) return;
    final cutoff = DateTime.now().subtract(Duration(days: _autoDeleteDays));
    final expiredIds = _allMessages
        .where((m) => m.isArchived && m.parsedTime.isBefore(cutoff))
        .map((m) => m.messageId)
        .toList();
    if (expiredIds.isNotEmpty) {
      await _permanentlyDeleteMessageIds(expiredIds);
    }
  }

  Future<void> _syncForegroundServiceState() async {
    await _foregroundService.syncService(
      enabled: _backgroundModeEnabled,
      statusText: _meshActive
          ? 'Mesh active (${_connectedPeers.length} peers) • Running in background'
          : 'Mesh ready • Running in background',
    );
  }

  Future<void> _pauseMeshForBackground() async {
    try {
      _meshService.clearSessionState();
      await _meshService.stopAll();
      if (mounted) {
        setState(() {
          _meshActive = false;
          _connectedPeers.clear();
          _syncedIdsPerPeer.clear();
          _selectedTargetPeerId = null;
        });
      }
    } catch (_) {}
  }

  Future<void> _resumeMeshFromBackground() async {
    await _sweepExpiredArchives();
    await _syncForegroundServiceState();
    await _requestPermissionsAndStartMesh();
  }

  Future<void> _checkMeshWatchdog() async {
    if (_appInBackground && !_backgroundModeEnabled) return;
    if (!_meshActive) {
      await _requestPermissionsAndStartMesh();
    }
  }

  Future<void> _restartMeshSession() async {
    if (_reloading) return;
    setState(() => _reloading = true);
    _showSnack('Re-scanning and refreshing mesh links...');
    try {
      await _meshService.stopAll();
      _meshService.clearSessionState();
      setState(() {
        _connectedPeers.clear();
        _syncedIdsPerPeer.clear();
        _selectedTargetPeerId = null;
        _meshActive = false;
      });
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await _requestPermissionsAndStartMesh();
    } finally {
      if (mounted) setState(() => _reloading = false);
    }
  }

  bool _hasPinSet() =>
      _pinCode != null && RegExp(r'^\d{4}$').hasMatch(_pinCode!);

  String _formatLockRemaining(int totalSeconds) {
    final safe = totalSeconds < 1 ? 1 : totalSeconds;
    if (safe >= 60) {
      final mins = safe ~/ 60;
      final secs = safe % 60;
      return secs == 0 ? '${mins}m' : '${mins}m ${secs}s';
    }
    return '${safe}s';
  }

  Future<void> _showPinLockedDialog(int lockedUntilMs) async {
    Timer? tickTimer;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          tickTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
            if (!ctx.mounted) {
              tickTimer?.cancel();
              return;
            }
            if (DateTime.now().millisecondsSinceEpoch >= lockedUntilMs) {
              tickTimer?.cancel();
              Navigator.pop(ctx);
            } else {
              setLocal(() {});
            }
          });

          final nowMs = DateTime.now().millisecondsSinceEpoch;
          final remSec = ((lockedUntilMs - nowMs) / 1000).ceil().clamp(
            1,
            86400,
          );
          final c = OfflineSosTheme.colorsOf(ctx);
          return AlertDialog(
            backgroundColor: c.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Row(
              children: [
                Icon(Icons.lock_clock_rounded, color: c.danger, size: 22),
                const SizedBox(width: 8),
                const Expanded(child: Text('PIN Locked')),
              ],
            ),
            content: Text(
              'Too many wrong PIN attempts (${PrefsSettingsRepository.maxPinAttempts}/${PrefsSettingsRepository.maxPinAttempts}). Try again in ${_formatLockRemaining(remSec)}.',
              style: TextStyle(fontSize: 13, color: c.textSecondary),
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  tickTimer?.cancel();
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: c.accent,
                  foregroundColor: Colors.white,
                ),
                child: const Text('OK'),
              ),
            ],
          );
        },
      ),
    ).whenComplete(() => tickTimer?.cancel());
  }

  /// Enforces a 5-attempt wrong-PIN limit before locking PIN checks for the
  /// user-configured duration (persisted across restarts).
  Future<bool> _ensureIdentityUnlocked({String? reason}) async {
    if (!_hasPinSet()) return true;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (_pinLockedUntilMs > nowMs) {
      await _showPinLockedDialog(_pinLockedUntilMs);
      return false;
    }
    if (_pinLockedUntilMs > 0 ||
        _pinFailedAttempts >= PrefsSettingsRepository.maxPinAttempts) {
      _pinFailedAttempts = 0;
      _pinLockedUntilMs = 0;
      unawaited(
        _settingsRepository.savePinLockState(
          failedAttempts: 0,
          lockedUntilMs: 0,
        ),
      );
    }

    final ctrl = TextEditingController();
    bool obscure = true;
    String? errorMsg;
    bool hitLockout = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: OfflineSosTheme.surfaceOf(ctx),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Enter 4-Digit PIN'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (reason != null && reason.isNotEmpty) ...[
                Text(
                  reason,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: OfflineSosTheme.textSecondaryOf(ctx),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                obscureText: obscure,
                maxLength: 4,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: '4-digit PIN',
                  errorText: errorMsg,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                    ),
                    onPressed: () => setLocal(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (ctrl.text.trim() == _pinCode) {
                  _pinFailedAttempts = 0;
                  _pinLockedUntilMs = 0;
                  await _settingsRepository.savePinLockState(
                    failedAttempts: 0,
                    lockedUntilMs: 0,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, true);
                  return;
                }
                _pinFailedAttempts++;
                final left =
                    PrefsSettingsRepository.maxPinAttempts - _pinFailedAttempts;
                if (left <= 0) {
                  _pinFailedAttempts = PrefsSettingsRepository.maxPinAttempts;
                  _pinLockedUntilMs =
                      DateTime.now().millisecondsSinceEpoch +
                      (_pinLockDurationSeconds * 1000);
                  hitLockout = true;
                  await _settingsRepository.savePinLockState(
                    failedAttempts: _pinFailedAttempts,
                    lockedUntilMs: _pinLockedUntilMs,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, false);
                } else {
                  await _settingsRepository.savePinLockState(
                    failedAttempts: _pinFailedAttempts,
                    lockedUntilMs: 0,
                  );
                  ctrl.clear();
                  setLocal(
                    () => errorMsg =
                        'Incorrect PIN · $left attempt${left == 1 ? '' : 's'} left',
                  );
                }
              },
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return false;
    if (ok == true) return true;
    if (hitLockout &&
        _pinLockedUntilMs > DateTime.now().millisecondsSinceEpoch) {
      await _showPinLockedDialog(_pinLockedUntilMs);
    }
    return false;
  }

  Future<void> _changePinLockDuration(int seconds) async {
    final unlocked = await _ensureIdentityUnlocked(
      reason: 'Enter PIN to change wrong-PIN lockout duration.',
    );
    if (!unlocked || !mounted) return;
    await _settingsRepository.savePinLockDurationSeconds(seconds);
    if (mounted) {
      setState(() => _pinLockDurationSeconds = seconds);
    }
    _showSnack('Wrong PIN lockout set to ${_formatLockRemaining(seconds)}');
  }

  Future<void> _openSetOrChangePinDialog() async {
    if (_hasPinSet()) {
      final unlocked = await _ensureIdentityUnlocked(
        reason: 'Enter current PIN before changing it.',
      );
      if (!unlocked) return;
    }
    if (!mounted) return;
    final res = await showSetPinBottomSheet(
      context,
      isChanging: _hasPinSet(),
      initialPin: _pinCode,
      initialQuestion: _securityQuestion,
      initialAnswer: _securityAnswer,
      securityQuestions: _securityQuestions,
    );
    if (res == null) return;
    await _settingsRepository.savePinAndRecovery(
      pin: res.pin,
      question: res.question,
      answer: res.answer,
    );
    if (mounted) {
      setState(() {
        _pinCode = res.pin;
        _securityQuestion = res.question;
        _securityAnswer = res.answer;
        _pinFailedAttempts = 0;
        _pinLockedUntilMs = 0;
      });
    }
    _showSnack('Security PIN saved');
  }

  Future<void> _removePin() async {
    if (!_hasPinSet()) return;
    final unlocked = await _ensureIdentityUnlocked();
    if (!unlocked || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: OfflineSosTheme.surfaceOf(ctx),
        title: const Text('Remove 4-Digit PIN?'),
        content: const Text(
          'Personal/medical details and tag edits will no longer require a PIN.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: OfflineSosTheme.colorsOf(ctx).danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove PIN'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _settingsRepository.clearPin();
    if (mounted) {
      setState(() {
        _pinCode = null;
        _securityAnswer = '';
        _pinFailedAttempts = 0;
        _pinLockedUntilMs = 0;
      });
    }
    _showSnack('4-digit PIN removed');
  }

  Future<void> _openForgotPinDialog() async {
    if (!_hasPinSet()) return;
    final ansCtrl = TextEditingController();
    final newPinCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: OfflineSosTheme.surfaceOf(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Reset PIN via Security Question'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _securityQuestion,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ansCtrl,
                decoration: const InputDecoration(labelText: 'Your Answer'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: newPinCtrl,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(labelText: 'New 4-Digit PIN'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset PIN'),
          ),
        ],
      ),
    );

    if (ok == true) {
      if (_securityAnswer.trim().isEmpty ||
          ansCtrl.text.trim().toLowerCase() !=
              _securityAnswer.trim().toLowerCase()) {
        _showSnack('Security answer does not match');
        return;
      }
      final np = newPinCtrl.text.trim();
      if (!RegExp(r'^\d{4}$').hasMatch(np)) {
        _showSnack('New PIN must be 4 digits');
        return;
      }
      await _settingsRepository.resetPin(np);
      if (mounted) {
        setState(() {
          _pinCode = np;
          _pinFailedAttempts = 0;
          _pinLockedUntilMs = 0;
        });
      }
      _showSnack('PIN reset successful');
    }
  }

  Future<void> _openEditOwnerAndDetailsDialog() async {
    final unlocked = await _ensureIdentityUnlocked(
      reason: 'Enter PIN to edit your profile and medical records.',
    );
    if (!unlocked || !mounted) return;

    final res = await showMedicalIdEditorScreen(
      context,
      deviceModel: _deviceModel,
      initialDeviceName: _savedDeviceName,
      initialFullName: _medName,
      initialBloodGroup: _medBloodGroup,
      initialAllergies: _medAllergies,
      initialConditions: _medConditions,
      initialMedications: _medMedications,
      initialNotes: _medNotes,
      initialPhone: _medPhone,
      initialEmergencyPhone: _medParentPhone,
      initialAddress: _medAddress,
      initialIdType: _medIdName,
      initialIdNumber: _medIdNumber,
      initialExtras: _extraDetails,
    );
    if (res == null) return;

    final cleanName = res.deviceName.trim().isEmpty
        ? ''
        : _normalizeDeviceName(res.deviceName);
    await _settingsRepository.saveOwnerAndPersonalDetails(
      deviceName: cleanName,
      medName: res.fullName,
      medPhone: res.phone,
      medParentPhone: res.emergencyPhone,
      medAddress: res.address,
      medIdName: res.idType,
      medIdNumber: res.idNumber,
      medBloodGroup: res.bloodGroup,
      medAllergies: res.allergies,
      medConditions: res.conditions,
      medMedications: res.medications,
      medNotes: res.notes,
      extraDetails: res.extras,
    );

    if (mounted) {
      setState(() {
        _savedDeviceName = cleanName;
        _medName = res.fullName;
        _medPhone = res.phone;
        _medParentPhone = res.emergencyPhone;
        _medAddress = res.address;
        _medIdName = res.idType;
        _medIdNumber = res.idNumber;
        _medBloodGroup = res.bloodGroup;
        _medAllergies = res.allergies;
        _medConditions = res.conditions;
        _medMedications = res.medications;
        _medNotes = res.notes;
        _extraDetails
          ..clear()
          ..addAll(res.extras);
      });
    }
    _showSnack('Identity & Medical ID saved');
    if (_meshActive) {
      await _requestPermissionsAndStartMesh();
    }
  }

  Future<void> _openEditGuardianDialog() async {
    final unlocked = await _ensureIdentityUnlocked(
      reason: 'Enter PIN to edit emergency guardian contact.',
    );
    if (!unlocked || !mounted) return;

    final res = await showGuardianBottomSheet(
      context,
      initialName: _guardianName,
      initialPhone: _guardianPhone,
      initialRelationship: _guardianRelationship,
    );
    if (res == null) return;

    await _settingsRepository.saveGuardian(
      name: res.name,
      phone: res.phone,
      relationship: res.relationship,
    );
    if (mounted) {
      setState(() {
        _guardianName = res.name;
        _guardianPhone = res.phone;
        _guardianRelationship = res.relationship;
      });
    }
    _showSnack('Guardian saved');
  }

  Future<void> _clearGuardian() async {
    final unlocked = await _ensureIdentityUnlocked();
    if (!unlocked) return;
    await _settingsRepository.clearGuardian();
    if (mounted) {
      setState(() {
        _guardianName = '';
        _guardianPhone = '';
        _guardianRelationship = '';
      });
    }
    _showSnack('Guardian removed');
  }

  Future<void> _clearPersonalDetails() async {
    final unlocked = await _ensureIdentityUnlocked();
    if (!unlocked) return;
    await _settingsRepository.clearPersonalDetails();
    if (mounted) {
      setState(() {
        _medName = '';
        _medPhone = '';
        _medParentPhone = '';
        _medAddress = '';
        _medIdName = '';
        _medIdNumber = '';
        _medBloodGroup = '';
        _medAllergies = '';
        _medConditions = '';
        _medMedications = '';
        _medNotes = '';
        _extraDetails.clear();
      });
    }
    _showSnack('Personal/medical details cleared');
  }

  // Verifies runtime permissions and hardware radios (Airplane Mode disables
  // Bluetooth/Wi-Fi by default) before starting Nearby Connections.
  Future<void> _requestPermissionsAndStartMesh({
    bool requestCorePermissions = false,
  }) async {
    try {
      if (Platform.isAndroid) {
        if (requestCorePermissions) {
          await [
            Permission.bluetoothScan,
            Permission.bluetoothAdvertise,
            Permission.bluetoothConnect,
            Permission.nearbyWifiDevices,
            Permission.locationWhenInUse,
          ].request();
        }

        final btGranted =
            await Permission.bluetoothScan.isGranted &&
            await Permission.bluetoothConnect.isGranted &&
            await Permission.bluetoothAdvertise.isGranted;
        final nearbyWifiGranted = await Permission.nearbyWifiDevices.isGranted;
        final locGranted = await Permission.locationWhenInUse.isGranted;
        _bluetoothPermGranted = btGranted;
        _locationPermGranted = locGranted;

        if (!btGranted || !nearbyWifiGranted || !locGranted) {
          if (mounted) {
            setState(() {
              _meshActive = false;
              _meshDiagnosticHint = 'Grant Bluetooth, Nearby Devices & Location permissions for peer scanning.';
            });
          }
          return;
        }

        final btService = await Permission.bluetooth.serviceStatus;
        final locService = await Permission.locationWhenInUse.serviceStatus;
        final btOff = btService == ServiceStatus.disabled;
        final locOff = locService == ServiceStatus.disabled;
        _bluetoothOn = !btOff;
        _locationOn = !locOff;
        if (mounted) setState(() {});

        if (btOff || locOff) {
          final hint = (btOff && locOff)
              ? 'Bluetooth & Location are OFF. Turn both ON (Airplane mode can stay on) to scan peers.'
              : btOff
              ? 'Bluetooth is OFF (Airplane mode disables it). Turn ON Bluetooth & Wi-Fi to scan.'
              : 'Location is OFF. Turn ON system Location for Android peer discovery.';
          if (mounted) {
            setState(() {
              _meshActive = false;
              _meshDiagnosticHint = hint;
            });
          }
          return;
        }
      }
      await _startMesh();
    } catch (e) {
      _log('Permission/mesh start error: $e');
      if (mounted) {
        setState(() {
          _meshActive = false;
          _meshDiagnosticHint = 'Could not start peer scanner. Check Bluetooth, Wi-Fi & Location.';
        });
      }
    }
  }

  Future<void> _startMesh() async {
    final localName = _effectiveDisplayName();
    try {
      await _meshService.startMesh(
        localAdvertiserName: localName,
        isAlreadyConnected: (id) => _connectedPeers.containsKey(id),
        markConnected: (id, label) {
          _connectedPeers[id] = label;
        },
      );
      _log('Mesh cluster active ($localName)');
      if (mounted) {
        setState(() {
          _meshActive = true;
          _meshDiagnosticHint = null;
        });
      }
      await _syncForegroundServiceState();
      await _syncQueuedMessagesToPeers();
    } catch (e) {
      _log('startMesh error: $e');
      final errText = e.toString();
      final isRadioErr =
          errText.contains('8007') || errText.contains('STATUS_RADIO_ERROR');
      if (mounted) {
        setState(() {
          _meshActive = false;
          _meshDiagnosticHint = isRadioErr
              ? 'Radio error (8007): Enable BOTH Bluetooth & Wi-Fi (Airplane Mode can stay ON), then tap Retry.'
              : 'Nearby discovery blocked — ensure Bluetooth, Wi-Fi & Location are ON.';
        });
      }
    }
  }

  void _handlePeerConnected(String endpointId, String peerLabel) {
    if (!mounted) return;
    _log('Peer connected: $peerLabel ($endpointId)');
    _pendingHistoryPeerIds.add(endpointId);
    setState(() {
      _connectedPeers[endpointId] = peerLabel;
      _meshActive = true;
    });
    unawaited(_syncForegroundServiceState());
    unawaited(_syncQueuedMessagesToPeers());
    if (_mainTab == 1) unawaited(_maybePromptForMissedHistory());
  }

  void _handlePeerDisconnected(String endpointId) {
    if (!mounted) return;
    final lostLabel = _connectedPeers[endpointId] ?? endpointId;
    _log('Peer disconnected: $lostLabel');
    _syncedIdsPerPeer.remove(endpointId);
    setState(() {
      _connectedPeers.remove(endpointId);
      if (_selectedTargetPeerId == endpointId) {
        _selectedTargetPeerId = null;
      }
    });
    unawaited(_syncForegroundServiceState());
  }

  void _handleIncomingBytes(String senderEndpointId, Uint8List bytes) {
    try {
      final historyRequest = MeshHistorySyncRequest.fromBytes(bytes);
      if (historyRequest != null) {
        unawaited(_sendRequestedHistory(senderEndpointId, historyRequest));
        return;
      }

      final historyItem = MeshHistorySyncItem.fromBytes(bytes);
      final rawIncoming = historyItem?.message ?? SosMessage.fromBytes(bytes);
      if (rawIncoming == null || rawIncoming.messageId.isEmpty) return;

      final decision = MeshRouter.evaluateIncoming(
        message: rawIncoming,
        localDisplayIdentity: _effectiveDisplayName(),
        fallbackNodeId: _fallbackNodeId,
        connectedPeerCount: _connectedPeers.length,
        seenIds: _seenIds,
        deletedIds: _deletedIds,
      );

      if (decision.isTombstoned || decision.isDuplicate) {
        if (decision.isDuplicate) {
          _duplicatesDropped += 1;
        }
        return;
      }

      _seenIds.add(rawIncoming.messageId);
      _syncedIdsPerPeer
          .putIfAbsent(senderEndpointId, () => <String>{})
          .add(rawIncoming.messageId);

      if (decision.shouldDeliverLocally) {
        final localPacket = rawIncoming.copyWith(
          deliveryStatus: historyItem != null
              ? 'Recovered'
              : (rawIncoming.hopCount > 0
                    ? 'Relayed · H${rawIncoming.hopCount}'
                    : 'Received'),
        );
        _allMessages.insert(0, localPacket);
        if (_mainTab != 1) {
          _unreadMessageIds.add(localPacket.messageId);
        }
        _log(
          '${historyItem != null ? 'Recovered' : 'Delivered'} packet '
          '${localPacket.category} from ${localPacket.senderNode}',
        );
        if (mounted) setState(() {});
        unawaited(_saveMessages());
        if (historyItem == null) {
          unawaited(
            _notificationService.showForIncomingMessage(
              message: localPacket,
              notifMode: _notifMode,
            ),
          );
        }
      }

      if (historyItem == null && decision.forwardedMessage != null) {
        unawaited(
          _relayToConnectedPeers(
            decision.forwardedMessage!,
            excludeEndpointId: senderEndpointId,
          ),
        );
      }
    } catch (e) {
      _log('Incoming payload error: $e');
    }
  }

  Future<void> _maybePromptForMissedHistory() async {
    _pendingHistoryPeerIds.removeWhere(
      (peerId) => !_connectedPeers.containsKey(peerId),
    );
    if (!mounted ||
        _mainTab != 1 ||
        _historyPromptOpen ||
        _pendingHistoryPeerIds.isEmpty) {
      return;
    }

    _historyPromptOpen = true;
    _MissedHistoryChoice? choice;
    try {
      choice = await showDialog<_MissedHistoryChoice>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Recover missed items?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Choose what to retrieve from connected peers. Up to 25 '
                    'recent items per peer will be checked; duplicates are skipped. '
                    'Private chats are only returned to their intended device.',
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFFF512F),
                  ),
                  title: const Text('Alerts only'),
                  onTap: () =>
                      Navigator.pop(context, _MissedHistoryChoice.alertsOnly),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.chat_bubble_outline,
                    color: Color(0xFF0EA5E9),
                  ),
                  title: const Text('Chats only'),
                  onTap: () =>
                      Navigator.pop(context, _MissedHistoryChoice.chatsOnly),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.forum_outlined,
                    color: Color(0xFF8B5CF6),
                  ),
                  title: const Text('Alerts and chats'),
                  onTap: () =>
                      Navigator.pop(context, _MissedHistoryChoice.both),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.close_rounded),
                  title: const Text('Nothing'),
                  onTap: () =>
                      Navigator.pop(context, _MissedHistoryChoice.nothing),
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      _historyPromptOpen = false;
    }

    if (choice == null || !mounted) return;
    final peerIds = _pendingHistoryPeerIds
        .where(_connectedPeers.containsKey)
        .toList();
    _pendingHistoryPeerIds.removeAll(peerIds);
    if (choice == _MissedHistoryChoice.nothing) return;

    final request = MeshHistorySyncRequest(
      includeAlerts:
          choice == _MissedHistoryChoice.alertsOnly ||
          choice == _MissedHistoryChoice.both,
      includeChats:
          choice == _MissedHistoryChoice.chatsOnly ||
          choice == _MissedHistoryChoice.both,
    );
    var sentCount = 0;
    for (final peerId in peerIds) {
      if (!_connectedPeers.containsKey(peerId)) continue;
      try {
        await _meshService.sendBytes(peerId, request.toBytes());
        sentCount++;
      } catch (e) {
        _pendingHistoryPeerIds.add(peerId);
        _log('History request failed for ${_connectedPeers[peerId]}: $e');
      }
    }

    if (sentCount > 0) {
      _showSnack(
        'Recovery requested from $sentCount peer${sentCount == 1 ? '' : 's'}.',
      );
    } else if (peerIds.isNotEmpty) {
      _showSnack('Could not request missed items. Check the mesh connection.');
    } else {
      _showSnack('No connected peers are available for recovery.');
    }
  }

  Future<void> _sendRequestedHistory(
    String endpointId,
    MeshHistorySyncRequest request,
  ) async {
    final peerLabel = _connectedPeers[endpointId];
    if (peerLabel == null) return;

    final selectedMessages = _allMessages.where((message) {
      if (message.isArchived || _deletedIds.contains(message.messageId)) {
        return false;
      }
      if (message.isDirect) {
        return request.includeChats && message.targetNode == peerLabel;
      }
      return (request.includeAlerts && message.isAlertItem) ||
          (request.includeChats && !message.isAlertItem);
    }).toList();

    var sentCount = 0;
    for (final message in selectedMessages) {
      if (sentCount >= 25) break;
      final prepared = message.isDirect
          ? message
          : MeshRouter.preparePeerSyncForward(
              message: message,
              connectedPeerCount: _connectedPeers.length,
              deletedIds: _deletedIds,
            );
      if (prepared == null) continue;

      try {
        await _meshService.sendBytes(
          endpointId,
          MeshHistorySyncItem(prepared).toBytes(),
        );
        sentCount++;
      } catch (e) {
        _log('History response failed for $peerLabel: $e');
        break;
      }
    }
    _log('Sent $sentCount requested history items to $peerLabel');
  }

  Future<int> _relayToConnectedPeers(
    SosMessage msg, {
    String? excludeEndpointId,
    bool skipAlreadySynced = false,
  }) async {
    final wireMsg = msg.copyWith(
      deliveryStatus: msg.isDirect ? 'Direct' : 'Mesh',
    );
    final payloadBytes = wireMsg.toBytes();
    final targets = _connectedPeers.keys.where((id) {
      if (id == excludeEndpointId) return false;
      if (skipAlreadySynced &&
          (_syncedIdsPerPeer[id]?.contains(msg.messageId) ?? false)) {
        return false;
      }
      return true;
    }).toList();
    int successCount = 0;
    for (final peerId in targets) {
      try {
        await _meshService.sendBytes(peerId, payloadBytes);
        _syncedIdsPerPeer
            .putIfAbsent(peerId, () => <String>{})
            .add(msg.messageId);
        successCount++;
      } catch (e) {
        _log('Relay send error to $peerId: $e');
      }
    }
    return successCount;
  }

  Future<void> _syncQueuedMessagesToPeers() async {
    if (_connectedPeers.isEmpty) return;
    final items = _allMessages
        .where((message) => message.deliveryStatus.startsWith('Queued'))
        .take(25)
        .toList();
    bool updatedQueued = false;
    for (final msg in items) {
      final prepared = MeshRouter.preparePeerSyncForward(
        message: msg,
        connectedPeerCount: _connectedPeers.length,
        deletedIds: _deletedIds,
      );
      if (prepared != null) {
        final sent = await _relayToConnectedPeers(
          prepared,
          skipAlreadySynced: true,
        );
        if (sent > 0 && msg.deliveryStatus.startsWith('Queued')) {
          final idx = _allMessages.indexWhere(
            (m) => m.messageId == msg.messageId,
          );
          if (idx >= 0) {
            _allMessages[idx] = msg.copyWith(
              deliveryStatus: 'Synced ($sent peer${sent == 1 ? '' : 's'})',
            );
            updatedQueued = true;
          }
        }
      }
    }
    if (updatedQueued) {
      if (mounted) setState(() {});
      await _saveMessages();
    }
  }

  String _buildMedicalSummary() {
    final parts = <String>[];
    if (_medName.isNotEmpty) parts.add('Name: $_medName');
    if (_medBloodGroup.isNotEmpty) parts.add('Blood: $_medBloodGroup');
    if (_medAllergies.isNotEmpty) parts.add('Allergies: $_medAllergies');
    if (_medConditions.isNotEmpty) parts.add('Conditions: $_medConditions');
    if (_medMedications.isNotEmpty) parts.add('Meds: $_medMedications');
    if (_medNotes.isNotEmpty) parts.add('Notes: $_medNotes');
    if (_medPhone.isNotEmpty) parts.add('Phone: $_medPhone');
    if (_medParentPhone.isNotEmpty) parts.add('Emergency: $_medParentPhone');
    if (_guardianName.isNotEmpty || _guardianPhone.isNotEmpty) {
      parts.add('Guardian: $_guardianName $_guardianPhone'.trim());
    }
    if (_medAddress.isNotEmpty) parts.add('Addr: $_medAddress');
    if (_medIdName.isNotEmpty || _medIdNumber.isNotEmpty) {
      parts.add('ID: $_medIdName $_medIdNumber'.trim());
    }
    for (final e in _extraDetails) {
      if (e.value.isNotEmpty) {
        parts.add('${e.label.isNotEmpty ? e.label : 'Info'}: ${e.value}');
      }
    }
    return parts.join(' | ');
  }

  Future<void> _sendSos({
    required bool attachLocation,
    required bool forceMeshBroadcast,
  }) async {
    if (_sending) return;
    if (mounted) setState(() => _sending = true);

    try {
      final tag = _tagFor(_selectedTagName);
      final isAlert = _isAlertTag(tag.name);

      final baseParts = <String>[];
      if (tag.defaultValue != null && tag.defaultValue!.trim().isNotEmpty) {
        baseParts.add(tag.defaultValue!.trim());
      }
      if (tag.isMedical) {
        final med = _buildMedicalSummary();
        if (med.isNotEmpty) baseParts.add(med);
      }
      if (baseParts.isEmpty) {
        baseParts.add('${tag.name} ${isAlert ? 'Emergency' : 'Update'}');
      }
      if (isAlert) {
        unawaited(HapticFeedback.heavyImpact());
      }

      String? locStr;
      double? lat;
      double? lng;
      final wantsLocation = attachLocation || tag.isLocation;
      if (wantsLocation) {
        final pos = await _locationService.fetchCurrentOrFallback(
          cachedFallback: _lastPosition,
        );
        if (pos != null) {
          _lastPosition = pos;
          lat = pos.latitude;
          lng = pos.longitude;
          locStr =
              'GPS ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
        }
      }

      final combinedText = locStr != null
          ? '${baseParts.join(' • ')} [$locStr]'
          : baseParts.join(' • ');

      final useDirect =
          !forceMeshBroadcast &&
          _selectedTargetPeerId != null &&
          _connectedPeers.containsKey(_selectedTargetPeerId);

      final targetPeerLabel = useDirect
          ? _connectedPeers[_selectedTargetPeerId]
          : null;

      final now = DateTime.now();
      final msgId =
          '${now.microsecondsSinceEpoch}_${_fallbackNodeId}_${_allMessages.length}';

      final msg = SosMessage(
        messageId: msgId,
        senderNode: _effectiveDisplayName(),
        senderRole: 'Owner',
        category: tag.name,
        routeAsAlert: isAlert,
        text: combinedText,
        includesLocation: lat != null && lng != null,
        lat: lat,
        lng: lng,
        hopCount: 0,
        timestamp: now.toIso8601String(),
        isDirect: useDirect,
        targetNode: targetPeerLabel,
        deliveryStatus: useDirect ? 'Direct' : 'Mesh',
      );

      _seenIds.add(msg.messageId);
      _allMessages.insert(0, msg);

      int relayedCount = 0;
      bool directSent = false;

      final payloadBytes = msg.toBytes();
      if (useDirect && _selectedTargetPeerId != null) {
        try {
          await _meshService.sendBytes(_selectedTargetPeerId!, payloadBytes);
          _syncedIdsPerPeer
              .putIfAbsent(_selectedTargetPeerId!, () => <String>{})
              .add(msg.messageId);
          directSent = true;
        } catch (e) {
          _log('Direct send failed: $e');
        }
      } else {
        relayedCount = await _relayToConnectedPeers(msg);
      }

      final String statusText;
      if (useDirect) {
        statusText = directSent
            ? 'Delivered to $targetPeerLabel'
            : 'Queued ($targetPeerLabel offline)';
      } else {
        statusText = relayedCount > 0
            ? 'Relayed ($relayedCount)'
            : 'Queued (0 peers)';
      }

      final idx = _allMessages.indexWhere((m) => m.messageId == msg.messageId);
      if (idx >= 0) {
        _allMessages[idx] = msg.copyWith(deliveryStatus: statusText);
      }

      await _saveMessages();
      if (mounted) setState(() {});
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _showSnack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openSlotPicker(int gridIdx) async {
    final editableIdx = gridIdx - 2;
    if (editableIdx < 0 || editableIdx >= _editableHomeSlots.length) return;
    final previousTag = _editableHomeSlots[editableIdx];
    final available = _allAvailableTags().where((t) => !t.isFixed).toList();

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final colors = OfflineSosTheme.colorsOf(ctx);
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.88,
          expand: false,
          builder: (ctx, scrollCtrl) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: Row(
                  children: [
                    Icon(
                      Icons.swap_horiz_rounded,
                      size: 20,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Select Tag for Slot ${editableIdx + 3}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: colors.borderSubtle),
              Expanded(
                child: ListView.separated(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                  itemCount: available.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, i) {
                    final t = available[i];
                    final tint = colors.readableTagColor(t.color);
                    final isCurrentSlot = t.name == previousTag;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: isCurrentSlot ? tint : colors.borderSubtle,
                          width: isCurrentSlot ? 1.5 : 1,
                        ),
                      ),
                      tileColor: colors.surfaceInput,
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.solidTint(tint, 0.18),
                        ),
                        child: Icon(t.icon, size: 19, color: tint),
                      ),
                      title: Text(
                        t.name,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        t.defaultValue?.isNotEmpty == true
                            ? t.defaultValue!
                            : t.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit preset message',
                            icon: Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: colors.textMuted,
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openAddOrEditTagDialog(existing: t);
                            },
                          ),
                          Icon(
                            isCurrentSlot
                                ? Icons.check_circle_rounded
                                : Icons.add_circle_outline_rounded,
                            size: 19,
                            color: isCurrentSlot ? tint : colors.textMuted,
                          ),
                        ],
                      ),
                      onTap: () => Navigator.pop(ctx, t.name),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
    if (picked != null) {
      final updated = List<String>.from(_editableHomeSlots);
      updated[editableIdx] = picked;
      await _settingsRepository.saveSlotTags(updated);
      if (mounted) {
        setState(() {
          _editableHomeSlots = updated;
          if (_selectedTagName == previousTag) {
            _selectedTagName = picked;
          }
        });
      }
    }
  }

  Future<void> _openFilterMenu() async {
    final tags = _allAvailableTags().map((t) => t.name).toList();
    final temp = Set<String>.from(_selectedFilterTags);

    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final colors = OfflineSosTheme.colorsOf(ctx);
          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.tune_rounded, size: 19, color: colors.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Filter Feed by Tags',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        temp.clear();
                        Navigator.pop(ctx, true);
                      },
                      child: const Text('Clear'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: tags.map((name) {
                    final sel = temp.contains(name);
                    return FilterChip(
                      label: Text(name),
                      selected: sel,
                      onSelected: (v) {
                        setLocal(() {
                          if (v) {
                            temp.add(name);
                          } else {
                            temp.remove(name);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text(
                    'Apply Tag Filter',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (applied == true && mounted) {
      setState(() => _selectedFilterTags = temp.toList());
    }
  }

  Future<void> _openCategoryArchiveSheet() async {
    final activeForSubTab = _allMessages
        .where(
          (m) => !m.isArchived && _messageIsAlert(m) == (_messagesSubTab == 1),
        )
        .toList();
    final counts = <String, int>{};
    for (final m in activeForSubTab) {
      for (final tagName in m.allTags.toSet()) {
        counts[tagName] = (counts[tagName] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) return;

    final chosenCat = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final colors = OfflineSosTheme.colorsOf(ctx);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Archive Entire Category',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ...counts.entries.map((e) {
                final t = _tagFor(e.key);
                final tint = colors.readableTagColor(t.color);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: colors.borderSubtle),
                    ),
                    tileColor: colors.surfaceInput,
                    leading: CircleAvatar(
                      backgroundColor: colors.solidTint(t.color, 0.18),
                      child: Icon(t.icon, size: 18, color: tint),
                    ),
                    title: Text(
                      e.key,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    trailing: Text(
                      '${e.value} item${e.value == 1 ? '' : 's'}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: colors.textSecondary,
                      ),
                    ),
                    onTap: () => Navigator.pop(ctx, e.key),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );

    if (chosenCat != null) {
      final ids = activeForSubTab
          .where((m) => m.allTags.contains(chosenCat))
          .map((m) => m.messageId);
      await _archiveMessageIds(ids);
    }
  }

  Future<void> _archiveMessageIds(Iterable<String> ids) async {
    final idSet = ids.toSet();
    if (idSet.isEmpty) return;
    for (int i = 0; i < _allMessages.length; i++) {
      if (idSet.contains(_allMessages[i].messageId)) {
        _allMessages[i] = _allMessages[i].copyWith(isArchived: true);
      }
    }
    _selectedMessageIds.removeAll(idSet);
    _unreadMessageIds.removeAll(idSet);
    if (mounted) setState(() {});
    await _saveMessages();
  }

  Future<void> _restoreArchiveIds(Iterable<String> ids) async {
    final idSet = ids.toSet();
    if (idSet.isEmpty) return;
    for (int i = 0; i < _allMessages.length; i++) {
      if (idSet.contains(_allMessages[i].messageId)) {
        _allMessages[i] = _allMessages[i].copyWith(isArchived: false);
      }
    }
    _selectedArchiveIds.removeAll(idSet);
    if (mounted) setState(() {});
    await _saveMessages();
  }

  Future<void> _toggleArchiveItem(
    String messageId, {
    required bool archive,
  }) async {
    for (int i = 0; i < _allMessages.length; i++) {
      if (_allMessages[i].messageId == messageId) {
        _allMessages[i] = _allMessages[i].copyWith(isArchived: archive);
        break;
      }
    }
    _selectedMessageIds.remove(messageId);
    _selectedArchiveIds.remove(messageId);
    _unreadMessageIds.remove(messageId);
    if (mounted) setState(() {});
    await _saveMessages();
  }

  Future<void> _confirmAndDeleteMessages(Iterable<String> ids) async {
    final targetSet = ids.toSet();
    if (targetSet.isEmpty) return;
    final unlocked = await _ensureIdentityUnlocked(
      reason: 'Enter PIN to permanently delete stored packets.',
    );
    if (!unlocked || !mounted) return;
    final count = targetSet.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: OfflineSosTheme.surfaceOf(ctx),
        title: Text(
          count == 1
              ? 'Delete Message Permanently?'
              : 'Delete $count Messages Permanently?',
        ),
        content: const Text(
          'Deleted messages are blocked from re-appearing on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: OfflineSosTheme.colorsOf(ctx).danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _permanentlyDeleteMessageIds(targetSet);
      _showSnack(
        count == 1 ? 'Message permanently deleted' : '$count messages deleted',
      );
    }
  }

  Future<void> _copyMessageGps(SosMessage item) async {
    if (item.lat == null || item.lng == null) return;
    final coords = _displayFormats.formatCoords(item.lat!, item.lng!);
    await Clipboard.setData(ClipboardData(text: coords));
    _showSnack('GPS copied: $coords');
  }

  void _replyToMessage(SosMessage item) {
    String? matchedPeerId;
    for (final entry in _connectedPeers.entries) {
      if (entry.value.toLowerCase() == item.senderNode.toLowerCase()) {
        matchedPeerId = entry.key;
        break;
      }
    }
    setState(() {
      _selectedTargetPeerId = matchedPeerId;
      _mainTab = 1;
      _messagesSubTab = 0;
    });
    if (matchedPeerId != null) {
      _showSnack('Direct reply to ${item.senderNode}');
    } else {
      _showSnack('${item.senderNode} offline — replying to mesh chat');
    }
  }

  Future<void> _sendQuickChat(
    String text, {
    String? peerId,
    bool attachLocation = false,
    List<String> categories = const ['Chat'],
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return;

    final resolvedTags = <String>[];
    final seenTagKeys = <String>{};
    for (final raw in categories) {
      final cleanTag = raw.trim();
      if (cleanTag.isEmpty) continue;
      if (seenTagKeys.add(cleanTag.toLowerCase())) {
        resolvedTags.add(cleanTag);
      }
    }
    if (resolvedTags.isEmpty) {
      resolvedTags.add('Chat');
    }
    final primaryCategory = resolvedTags.first;

    double? lat;
    double? lng;
    if (attachLocation) {
      final pos = await _locationService.fetchCurrentOrFallback(
        cachedFallback: _lastPosition,
      );
      if (pos != null) {
        _lastPosition = pos;
        lat = pos.latitude;
        lng = pos.longitude;
      }
    }

    final now = DateTime.now();
    final useDirect = peerId != null && _connectedPeers.containsKey(peerId);
    final targetLabel = useDirect ? _connectedPeers[peerId] : null;
    final msg = SosMessage(
      messageId:
          '${now.microsecondsSinceEpoch}_${_fallbackNodeId}_${_allMessages.length}',
      senderNode: _effectiveDisplayName(),
      senderRole: 'Owner',
      category: primaryCategory,
      tags: resolvedTags,
      routeAsAlert: false,
      text: clean,
      includesLocation: lat != null && lng != null,
      lat: lat,
      lng: lng,
      hopCount: 0,
      timestamp: now.toIso8601String(),
      isDirect: useDirect,
      targetNode: targetLabel,
      deliveryStatus: useDirect ? 'Direct' : 'Mesh',
    );

    _seenIds.add(msg.messageId);
    _allMessages.insert(0, msg);
    if (mounted) setState(() {});

    int relayedCount = 0;
    bool directSent = false;
    final wireBytes = msg.toBytes();
    if (useDirect) {
      try {
        await _meshService.sendBytes(peerId, wireBytes);
        _syncedIdsPerPeer
            .putIfAbsent(peerId, () => <String>{})
            .add(msg.messageId);
        directSent = true;
      } catch (e) {
        _log('Direct chat failed: $e');
      }
    } else {
      relayedCount = await _relayToConnectedPeers(msg);
    }

    final statusText = useDirect
        ? (directSent
              ? 'Delivered to $targetLabel'
              : 'Queued ($targetLabel offline)')
        : (relayedCount > 0 ? 'Relayed ($relayedCount)' : 'Queued (0 peers)');

    final idx = _allMessages.indexWhere((m) => m.messageId == msg.messageId);
    if (idx >= 0) {
      _allMessages[idx] = msg.copyWith(deliveryStatus: statusText);
    }
    await _saveMessages();
    if (mounted) setState(() {});
  }

  Future<bool> _requirePinForCustomRouting() async {
    if (!_hasPinSet()) return true;
    return _ensureIdentityUnlocked(
      reason: 'Enter your 4-digit PIN to switch Alert / Chat routing for custom tags.',
    );
  }

  Future<String?> _openAddOrEditTagDialog({MeshTagItem? existing}) async {
    final isBuiltIn =
        existing != null && _builtInTags.any((b) => b.name == existing.name);
    final builtInBase = isBuiltIn
        ? _builtInTags.firstWhere((b) => b.name == existing.name)
        : null;
    final existingCustom = existing == null || isBuiltIn
        ? null
        : _customTagEntries.cast<CustomTagEntry?>().firstWhere(
            (c) => c?.name == existing.name,
            orElse: () => null,
          );

    if (!isBuiltIn && existing != null) {
      final unlocked = await _ensureIdentityUnlocked(
        reason: 'Enter PIN to edit custom tag presets.',
      );
      if (!unlocked || !mounted) return null;
    }

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final defCtrl = TextEditingController(
      text: existingCustom?.value ?? existing?.defaultValue ?? '',
    );
    bool isAlert = existing != null ? _isAlertTag(existing.name) : false;
    final presetChoices = builtInBase?.presetMessages ?? const <String>[];

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final c = OfflineSosTheme.colorsOf(ctx);
          final routeColor = isAlert ? c.accent : c.info;
          return Dialog(
            backgroundColor: c.surface,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: c.border),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: c.solidTint(routeColor, 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: c.solidBorder(routeColor, 0.4),
                          ),
                        ),
                        child: Icon(
                          existing?.icon ?? Icons.label_important_rounded,
                          size: 18,
                          color: routeColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          existing == null
                              ? 'New Custom Tag'
                              : 'Edit ${existing.name}',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: c.solidTint(routeColor, 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: c.solidBorder(routeColor, 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isAlert
                                  ? Icons.warning_amber_rounded
                                  : Icons.forum_rounded,
                              size: 13.5,
                              color: routeColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isAlert ? 'Alert' : 'Chat',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: routeColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (!isBuiltIn) ...[
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'Tag Name',
                        filled: true,
                        fillColor: c.surfaceInput,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (presetChoices.isNotEmpty) ...[
                    Text(
                      'QUICK PRESET MESSAGES',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: c.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...presetChoices.map((preset) {
                      final isChosen = defCtrl.text.trim() == preset;
                      final accent = isBuiltIn && builtInBase != null
                          ? c.readableTagColor(builtInBase.color)
                          : c.accent;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            defCtrl.text = preset;
                            setLocal(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isChosen
                                  ? c.solidTint(accent, 0.16)
                                  : c.surfaceSecondary,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isChosen ? accent : c.borderSubtle,
                                width: isChosen ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isChosen
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  size: 17,
                                  color: isChosen ? accent : c.textMuted,
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    preset,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: isChosen
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    controller: defCtrl,
                    maxLines: 3,
                    minLines: 1,
                    onChanged: (_) => setLocal(() {}),
                    decoration: InputDecoration(
                      labelText: 'Selected Preset Message (Sent on Tap)',
                      hintText: 'Message sent automatically with this tag',
                      filled: true,
                      fillColor: c.surfaceInput,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  if (isBuiltIn && builtInBase != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          defCtrl.text = builtInBase.defaultValue ?? '';
                          setLocal(() {});
                        },
                        child: const Text('Restore Original'),
                      ),
                    ),
                  const SizedBox(height: 6),
                  if (isBuiltIn)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: c.surfaceSecondary,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: c.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 16,
                            color: routeColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isAlert
                                  ? 'Important tag · always sent as an Alert.'
                                  : 'Status tag · always sent in Chat.',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Material(
                      color: c.surfaceSecondary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: c.borderSubtle),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: SwitchListTile(
                          value: isAlert,
                          contentPadding: EdgeInsets.zero,
                          secondary: Icon(
                            _hasPinSet()
                                ? Icons.lock_outline_rounded
                                : Icons.warning_amber_rounded,
                            size: 18,
                            color: isAlert ? c.accent : c.info,
                          ),
                          title: Text(
                            _hasPinSet()
                                ? 'Send as Emergency Alert (PIN)'
                                : 'Send as Emergency Alert',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onChanged: (v) async {
                            final ok = await _requirePinForCustomRouting();
                            if (!ok || !ctx.mounted) return;
                            setLocal(() => isAlert = v);
                          },
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: c.accent,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Save Tag'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (saved != true) return null;

    if (isBuiltIn) {
      _tagAlertOverrides.remove(existing.name);
      final editedText = defCtrl.text.trim();
      if (builtInBase != null &&
          editedText == (builtInBase.defaultValue ?? '')) {
        _tagDefaultTextOverrides.remove(existing.name);
      } else {
        _tagDefaultTextOverrides[existing.name] = editedText;
      }
      await _settingsRepository.saveTagAlertMap(_tagAlertOverrides);
      await _settingsRepository.saveTagDefaultTextMap(_tagDefaultTextOverrides);
      if (mounted) setState(() {});
      _showSnack('${existing.name} preset saved');
      return existing.name;
    }

    final cleanName = nameCtrl.text.trim();
    if (cleanName.isEmpty) {
      _showSnack('Tag name cannot be empty');
      return null;
    }
    if (_builtInTags.any(
      (b) => b.name.toLowerCase() == cleanName.toLowerCase(),
    )) {
      _showSnack('Built-in tag "$cleanName" already exists');
      return null;
    }

    final newEntry = CustomTagEntry(
      name: cleanName,
      value: defCtrl.text.trim(),
      sendAsAlert: isAlert,
    );

    if (existingCustom != null) {
      final idx = _customTagEntries.indexOf(existingCustom);
      if (idx >= 0) _customTagEntries[idx] = newEntry;
    } else {
      final dupIdx = _customTagEntries.indexWhere(
        (e) => e.name.toLowerCase() == cleanName.toLowerCase(),
      );
      if (dupIdx >= 0) {
        _customTagEntries[dupIdx] = newEntry;
      } else {
        _customTagEntries.add(newEntry);
      }
    }

    _tagAlertOverrides[cleanName] = isAlert;
    await _settingsRepository.saveCustomTags(_customTagEntries);
    await _settingsRepository.saveTagAlertMap(_tagAlertOverrides);
    if (mounted) setState(() {});
    _showSnack('$cleanName saved (${isAlert ? 'Alert' : 'Chat'})');
    return cleanName;
  }

  Future<void> _resetTagPresets() async {
    final unlocked = await _ensureIdentityUnlocked();
    if (!unlocked || !mounted) return;
    _tagAlertOverrides.clear();
    _tagDefaultTextOverrides.clear();
    await _settingsRepository.saveTagAlertMap(_tagAlertOverrides);
    await _settingsRepository.saveTagDefaultTextMap(_tagDefaultTextOverrides);
    if (mounted) setState(() {});
    _showSnack('Tag presets and alert routing restored to defaults');
  }

  Future<void> _deleteCustomTag(MeshTagItem tag) async {
    final unlocked = await _ensureIdentityUnlocked();
    if (!unlocked) return;
    _customTagEntries.removeWhere((c) => c.name == tag.name);
    _tagAlertOverrides.remove(tag.name);
    _tagDefaultTextOverrides.remove(tag.name);
    if (_selectedTagName == tag.name) {
      _selectedTagName = 'SOS';
    }
    await _settingsRepository.saveCustomTags(_customTagEntries);
    await _settingsRepository.saveTagAlertMap(_tagAlertOverrides);
    await _settingsRepository.saveTagDefaultTextMap(_tagDefaultTextOverrides);
    if (mounted) setState(() {});
  }

  int _computeStorageBytes() {
    try {
      final msgJson = jsonEncode(_allMessages.map((e) => e.toJson()).toList());
      final deletedJson = jsonEncode(_deletedIds.toList());
      return utf8.encode(msgJson).length + utf8.encode(deletedJson).length;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _openDiagnosticsScreen() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MeshDiagnosticsScreen(
          localNodeName: _effectiveDisplayName(),
          fallbackNodeId: _fallbackNodeId,
          deviceModel: _deviceModel,
          meshActive: _meshActive,
          diagnosticHint: _meshDiagnosticHint,
          connectedPeers: Map<String, String>.from(_connectedPeers),
          discoveredCount: _meshService.discoveredCount,
          allMessages: List<SosMessage>.from(_allMessages),
          duplicatesDropped: _duplicatesDropped,
          storageBytes: _computeStorageBytes(),
          backgroundModeEnabled: _backgroundModeEnabled,
          bluetoothOn: _bluetoothOn,
          locationOn: _locationOn,
          hasLocationFix: _lastPosition != null,
          diagnosticEvents: _formattedDiagnosticEvents(),
          onRestartMesh: _restartMeshSession,
          onClearEvents: _clearDiagnosticEvents,
        ),
      ),
    );
  }

  Future<bool> _authorizeDiagnosticDeletion() async {
    if (!_hasPinSet()) return true;
    return _ensureIdentityUnlocked(
      reason: 'Enter your PIN to manually delete diagnostic events.',
    );
  }

  Future<List<String>?> _clearDiagnosticEvents() async {
    if (_diagnosticEvents.isEmpty) return null;
    if (!await _authorizeDiagnosticDeletion() || !mounted) return null;

    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: OfflineSosTheme.surfaceOf(ctx),
            title: const Text('Clear all recent events?'),
            content: const Text(
              'This permanently removes the diagnostic event history stored '
              'on this device.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: OfflineSosTheme.colorsOf(ctx).danger,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Clear all'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted) return null;

    final cutoff = DateTime.now();
    var saved = false;
    await _queueDiagnosticEventWrite(() async {
      final eventsToKeep = _diagnosticEvents
          .where((event) => event.occurredAt.isAfter(cutoff))
          .toList();
      await _diagnosticEventRepository.saveEvents(eventsToKeep);
      _diagnosticEvents.removeWhere(
        (event) => !event.occurredAt.isAfter(cutoff),
      );
      saved = true;
    });
    if (!saved) {
      if (mounted) _showSnack('Could not clear recent events. Try again.');
      return null;
    }
    if (!mounted) return null;
    setState(() {});
    _showSnack('Recent events cleared');
    return _formattedDiagnosticEvents();
  }

  /// Guards permission_handler calls on non-mobile platforms (e.g. widget tests).
  Future<bool> _safeIsGranted(Permission perm) async {
    if (!Platform.isAndroid && !Platform.isIOS) return false;
    try {
      return await perm.isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<List<MeshPermissionItem>> _inspectAllPermissions() async {
    final checks = await Future.wait<bool>([
      _safeIsGranted(Permission.locationWhenInUse),
      _safeIsGranted(Permission.bluetoothScan),
      _safeIsGranted(Permission.bluetoothConnect),
      _safeIsGranted(Permission.bluetoothAdvertise),
      _safeIsGranted(Permission.nearbyWifiDevices),
      _safeIsGranted(Permission.notification),
    ]);
    final loc = checks[0];
    final btAll = checks[1] && checks[2] && checks[3];
    final nearbyWifi = checks[4];
    final notif = checks[5];

    return [
      MeshPermissionItem(
        id: 'location',
        title: 'Location',
        description: 'Find nearby peers and optionally attach GPS to SOS',
        granted: loc,
        icon: Icons.location_on_rounded,
        color: const Color(0xFF10B981),
      ),
      MeshPermissionItem(
        id: 'bluetooth',
        title: 'Bluetooth',
        description: 'Scan & connect to nearby devices offline',
        granted: btAll,
        icon: Icons.bluetooth_connected_rounded,
        color: const Color(0xFF0EA5E9),
      ),
      MeshPermissionItem(
        id: 'nearby_wifi',
        title: 'Nearby Wi-Fi',
        description: 'Fast direct device transfers offline',
        granted: nearbyWifi,
        icon: Icons.wifi_rounded,
        color: const Color(0xFFF59E0B),
      ),
      MeshPermissionItem(
        id: 'notification',
        title: 'Notifications',
        description: 'Receive emergency alert & message notifications',
        granted: notif,
        icon: Icons.notifications_active_rounded,
        color: const Color(0xFF8B5CF6),
      ),
    ];
  }

  Future<void> _requestSinglePermission(String id) async {
    try {
      switch (id) {
        case 'location':
          await Permission.locationWhenInUse.request();
          break;
        case 'bluetooth':
          await [
            Permission.bluetoothScan,
            Permission.bluetoothConnect,
            Permission.bluetoothAdvertise,
          ].request();
          break;
        case 'nearby_wifi':
          await Permission.nearbyWifiDevices.request();
          break;
        case 'notification':
          await Permission.notification.request();
          break;
        default:
          _log('Unknown permission identifier: $id');
          return;
      }
    } catch (e) {
      _log('Permission request failed ($id): $e');
    }
    if (mounted) {
      setState(() {});
      await _requestPermissionsAndStartMesh();
    }
  }

  /// Requests battery exemption if needed and opens Android settings for Unrestricted mode.
  Future<void> _requestBatteryOptimization() async {
    try {
      if (Platform.isAndroid) {
        final permStatus = await Permission.ignoreBatteryOptimizations.status;
        if (!permStatus.isGranted) {
          await Permission.ignoreBatteryOptimizations.request();
        }
        final opened =
            await _platformChannel.invokeMethod<bool>(
              'openBatteryOptimizationSettings',
            ) ??
            false;
        if (opened) {
          _showSnack(
            'Select Offline SOS -> Allow Unrestricted background activity',
          );
          return;
        }
      }
    } catch (e) {
      _log('Battery optimization settings error: $e');
    }
    await _openPermissionsSettings();
  }

  Future<void> _openPermissionsSettings() async {
    try {
      final opened = await openAppSettings();
      if (!opened && mounted) {
        _showSnack('Open Android App Info to manage permissions');
      }
    } catch (_) {
      _showSnack('Permissions controlled via system App Info');
    }
  }

  Future<void> _openMobileSystemSettings({
    required String method,
    required String label,
  }) async {
    if (!Platform.isAndroid) {
      await _openPermissionsSettings();
      return;
    }

    try {
      final opened = await _platformChannel.invokeMethod<bool>(method) ?? false;
      if (!opened && mounted) {
        _showSnack('Could not open $label settings');
      }
    } catch (e) {
      _log('Could not open $label settings: $e');
      if (mounted) _showSnack('Could not open $label settings');
    }
  }

  Future<void> _openBluetoothSystemSettings() => _openMobileSystemSettings(
    method: 'openBluetoothSettings',
    label: 'Bluetooth',
  );

  Future<void> _openLocationSystemSettings() => _openMobileSystemSettings(
    method: 'openLocationSettings',
    label: 'Location',
  );

  Future<void> _showSettingsReminderOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_prefSettingsReminderShown) ?? false) return;
    await prefs.setBool(_prefSettingsReminderShown, true);
    if (!mounted || _mainTab != 4) return;

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.tune_rounded, color: Color(0xFF8B5CF6)),
        title: const Text('Your privacy and background settings'),
        content: const Text(
          'Background running is off by default. Optional permissions are '
          'requested only when you choose Allow in the Permissions section.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryCard(
    SosMessage item,
    double scale, {
    bool allowArchiveSelection = false,
    bool showMessageSelection = false,
    int repeatCount = 1,
    VoidCallback? onArchiveGroup,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = allowArchiveSelection
        ? _selectedArchiveIds.contains(item.messageId)
        : _selectedMessageIds.contains(item.messageId);

    final localName = _effectiveDisplayName();
    return MessageEntryCard(
      item: item,
      tag: _tagFor(item.category),
      tagFor: _tagFor,
      scale: scale,
      isDark: isDark,
      isOutgoing: item.senderNode == localName,
      isUnread: _unreadMessageIds.contains(item.messageId),
      selected: selected,
      allowArchiveSelection: allowArchiveSelection,
      showMessageSelection: showMessageSelection,
      selectionModeActive: allowArchiveSelection
          ? _selectedArchiveIds.isNotEmpty
          : _selectedMessageIds.isNotEmpty,
      repeatCount: repeatCount,
      autoDeleteDays: _autoDeleteDays,
      displayFormats: _displayFormats,
      onMarkRead: () {
        if (_unreadMessageIds.remove(item.messageId) && mounted) {
          setState(() {});
        }
      },
      onSelectChanged: (v) {
        setState(() {
          if (allowArchiveSelection) {
            if (v == true) {
              _selectedArchiveIds.add(item.messageId);
            } else {
              _selectedArchiveIds.remove(item.messageId);
            }
          } else {
            if (v == true) {
              _selectedMessageIds.add(item.messageId);
            } else {
              _selectedMessageIds.remove(item.messageId);
            }
          }
        });
      },
      onArchive:
          onArchiveGroup ??
          () => _toggleArchiveItem(item.messageId, archive: true),
      onUnarchive: () => _toggleArchiveItem(item.messageId, archive: false),
      onDeletePermanent: () => _confirmAndDeleteMessages([item.messageId]),
      onCopyGps: item.includesLocation && item.lat != null && item.lng != null
          ? () => _copyMessageGps(item)
          : null,
      onReply:
          !allowArchiveSelection && item.senderNode != _effectiveDisplayName()
          ? () => _replyToMessage(item)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = OfflineSosTheme.colorsOf(context);
    final isDark = widget.isDark;
    final scale = _textScale;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final useNavigationRail = MediaQuery.sizeOf(context).width >= 840;

    final activeAlertsList = _allMessages
        .where((m) => !m.isArchived && _messageIsAlert(m))
        .toList();
    final activeMessagesList = _allMessages
        .where((m) => !m.isArchived && !_messageIsAlert(m))
        .toList();
    final archivedItems = _allMessages.where((m) => m.isArchived).toList();

    final storageBytes = _computeStorageBytes();

    Widget currentBody;
    switch (_mainTab) {
      case 0:
        currentBody = EmergencyTabView(
          scale: scale,
          bottomInset: bottomInset,
          localNodeName: _effectiveDisplayName(),
          activeTag: _tagFor(_selectedTagName),
          tiles: _emergencyGridTiles(),
          selectedTagName: _selectedTagName,
          connectedPeers: _connectedPeers,
          discoveredCount: _meshService.discoveredCount,
          meshActive: _meshActive,
          meshDiagnosticHint: _meshDiagnosticHint,
          sending: _sending,
          bluetoothAllowed: _bluetoothPermGranted && _bluetoothOn,
          locationAllowed: _locationPermGranted && _locationOn,
          onOpenDiagnostics: _openDiagnosticsScreen,
          onOpenPermissions: _openPermissionsSettings,
          onOpenBluetoothSettings: () =>
              unawaited(_openBluetoothSystemSettings()),
          onOpenLocationSettings: () =>
              unawaited(_openLocationSystemSettings()),
          onSelectTag: (name) => setState(() => _selectedTagName = name),
          onOpenSlotPicker: _openSlotPicker,
          onRetryMesh: _restartMeshSession,
          onSend: () =>
              _sendSos(attachLocation: true, forceMeshBroadcast: true),
        );
        break;
      case 1:
        currentBody = MessagesSectionTabView(
          scale: scale,
          bottomInset: bottomInset,
          messagesSubTab: _messagesSubTab,
          activeAlertsList: activeAlertsList,
          activeMessagesList: activeMessagesList,
          selectedFilterTags: _selectedFilterTags,
          selectedMessageIds: _selectedMessageIds,
          unreadIds: _unreadMessageIds,
          connectedPeers: _connectedPeers,
          selectedTargetPeerId: _selectedTargetPeerId,
          onSelectDirectPeer: (peerId) =>
              setState(() => _selectedTargetPeerId = peerId),
          onSendDirectChat:
              (
                txt, {
                peerId,
                attachLocation = false,
                categories = const ['Chat'],
              }) => _sendQuickChat(
                txt,
                peerId: peerId,
                attachLocation: attachLocation,
                categories: categories,
              ),
          availableTags: _allAvailableTags(),
          onAddCustomTag: () => _openAddOrEditTagDialog(),
          onRescanMesh: _restartMeshSession,
          tagFor: _tagFor,
          buildEntryCard: _buildEntryCard,
          onSubTabChanged: (sub) => setState(() => _messagesSubTab = sub),
          onOpenFilterMenu: _openFilterMenu,
          onOpenCategoryArchiveSheet: _openCategoryArchiveSheet,
          onMarkAllRead: () => setState(() => _unreadMessageIds.clear()),
          onToggleSelectAllVisible: (visible) {
            setState(() {
              final allSel = visible.every(
                (m) => _selectedMessageIds.contains(m.messageId),
              );
              if (allSel) {
                for (final m in visible) {
                  _selectedMessageIds.remove(m.messageId);
                }
              } else {
                for (final m in visible) {
                  _selectedMessageIds.add(m.messageId);
                }
              }
            });
          },
          onArchiveMessageIds: _archiveMessageIds,
        );
        break;
      case 2:
        currentBody = ArchiveTabView(
          scale: scale,
          bottomInset: bottomInset,
          autoDeleteDays: _autoDeleteDays,
          retentionOptions: _retentionOptions,
          allMessages: _allMessages,
          archivedItems: archivedItems,
          selectedArchiveIds: _selectedArchiveIds,
          storageBytes: storageBytes,
          unreadIds: _unreadMessageIds,
          tagFor: _tagFor,
          buildEntryCard: _buildEntryCard,
          onChangeRetentionDays: (days) async {
            final unlocked = await _ensureIdentityUnlocked(
              reason: 'Enter PIN to change archive retention.',
            );
            if (!unlocked) return;
            setState(() => _autoDeleteDays = days);
            await _saveMessages();
            await _sweepExpiredArchives();
          },
          onToggleSelectAllArchived: (items) {
            setState(() {
              final allSel = items.every(
                (m) => _selectedArchiveIds.contains(m.messageId),
              );
              if (allSel) {
                _selectedArchiveIds.clear();
              } else {
                _selectedArchiveIds.addAll(items.map((m) => m.messageId));
              }
            });
          },
          onRestoreArchiveIds: _restoreArchiveIds,
          onDeleteArchiveIds: _confirmAndDeleteMessages,
          onClearAllArchive: () =>
              _confirmAndDeleteMessages(archivedItems.map((m) => m.messageId)),
        );
        break;
      case 3:
        currentBody = IdentityTabView(
          scale: scale,
          bottomInset: bottomInset,
          pinCode: _pinCode,
          effectiveDisplayName: _effectiveDisplayName(),
          deviceModel: _deviceModel,
          fallbackNodeId: _fallbackNodeId,
          savedDeviceName: _savedDeviceName,
          guardianName: _guardianName,
          guardianPhone: _guardianPhone,
          guardianRelationship: _guardianRelationship,
          medName: _medName,
          medPhone: _medPhone,
          medParentPhone: _medParentPhone,
          medAddress: _medAddress,
          medIdName: _medIdName,
          medIdNumber: _medIdNumber,
          medBloodGroup: _medBloodGroup,
          medAllergies: _medAllergies,
          medConditions: _medConditions,
          medMedications: _medMedications,
          medNotes: _medNotes,
          extraDetails: _extraDetails,
          avatarIndex: _avatarIndex,
          onChangeAvatar: (idx) async {
            setState(() => _avatarIndex = idx);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setInt(_prefAvatarIndex, idx);
          },
          onSetOrChangePin: _openSetOrChangePinDialog,
          pinLockDurationSeconds: _pinLockDurationSeconds,
          onChangePinLockDuration: _changePinLockDuration,
          onVerifyPin: () => _ensureIdentityUnlocked(
            reason: 'Enter PIN to view clinical & medical details.',
          ),
          onRemovePin: _removePin,
          onForgotPin: _openForgotPinDialog,
          onEditOwnerAndDetails: _openEditOwnerAndDetailsDialog,
          onEditGuardian: _openEditGuardianDialog,
          onClearGuardian: _clearGuardian,
          onClearPersonalDetails: _clearPersonalDetails,
        );
        break;
      default:
        currentBody = SettingsTabView(
          scale: scale,
          bottomInset: bottomInset,
          isDark: isDark,
          onToggleTheme: widget.onToggleTheme,
          notifMode: _notifMode,
          backgroundModeEnabled: _backgroundModeEnabled,
          textScale: _textScale,
          displayFormats: _displayFormats,
          hasPinSet: _hasPinSet(),
          allTags: _allAvailableTags(),
          builtInTagNames: _builtInTags.map((b) => b.name).toList(),
          isAlertTag: _isAlertTag,
          effectiveDisplayName: _effectiveDisplayName(),
          connectedPeers: _connectedPeers,
          discoveredCount: _meshService.discoveredCount,
          meshActive: _meshActive,
          meshDiagnosticHint: _meshDiagnosticHint,
          storedMessageCount: _allMessages.length,
          storageBytes: storageBytes,
          duplicatesDropped: _duplicatesDropped,
          diagnosticEvents: _formattedDiagnosticEvents(),
          onOpenDiagnostics: _openDiagnosticsScreen,
          onClearDiagnosticEvents: _clearDiagnosticEvents,
          onRestartMesh: _restartMeshSession,
          onOpenPermissions: _openPermissionsSettings,
          onLoadPermissions: _inspectAllPermissions,
          onRequestPermission: _requestSinglePermission,
          onOpenAppSettings: _openPermissionsSettings,
          onRequestBatteryOptimization: _requestBatteryOptimization,
          onChangeNotifMode: (mode) async {
            if (mode == 'off') {
              final unlocked = await _ensureIdentityUnlocked(
                reason: 'Enter PIN to mute incoming SOS notifications.',
              );
              if (!unlocked) return;
            }
            setState(() => _notifMode = mode);
            await _settingsRepository.saveNotifMode(mode);
          },
          onToggleBackgroundMode: (val) async {
            if (!val) {
              final unlocked = await _ensureIdentityUnlocked(
                reason: 'Enter PIN to turn off background SOS monitoring.',
              );
              if (!unlocked) return;
            }
            setState(() => _backgroundModeEnabled = val);
            await _settingsRepository.saveBackgroundMode(val);
            await _syncForegroundServiceState();
            if (!val && _appInBackground && _meshActive) {
              _pausedMeshForBackground = true;
              await _pauseMeshForBackground();
            } else if (val && !_meshActive) {
              await _requestPermissionsAndStartMesh();
            }
          },
          onChangeTextScale: (val) async {
            final rounded = double.parse(
              val.clamp(0.50, 2.00).toStringAsFixed(2),
            );
            setState(() => _textScale = rounded);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setDouble(_prefTextScale, rounded);
          },
          onChangeDisplayFormats: (formats) async {
            setState(() => _displayFormats = formats);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(
              MeshDisplayFormats.prefDateKey,
              formats.dateFormat.name,
            );
            await prefs.setString(
              MeshDisplayFormats.prefTimeKey,
              formats.timeFormat.name,
            );
            await prefs.setString(
              MeshDisplayFormats.prefLocationKey,
              formats.locationFormat.name,
            );
          },
          onSetTagAlertOverride: (tagName, value) async {
            if (_isBuiltInTagName(tagName)) return;
            final unlocked = await _requirePinForCustomRouting();
            if (!unlocked) return;
            _tagAlertOverrides[tagName] = value;
            final idx = _customTagEntries.indexWhere((c) => c.name == tagName);
            if (idx >= 0) {
              _customTagEntries[idx] = _customTagEntries[idx].copyWith(
                sendAsAlert: value,
              );
              await _settingsRepository.saveCustomTags(_customTagEntries);
            }
            await _settingsRepository.saveTagAlertMap(_tagAlertOverrides);
            if (mounted) setState(() {});
          },
          onEditTag: (tag) => _openAddOrEditTagDialog(existing: tag),
          onDeleteCustomTag: _deleteCustomTag,
          onAddCustomTag: () => _openAddOrEditTagDialog(),
          onResetTagPresets: _resetTagPresets,
        );
        break;
    }

    final navItems = [
      (icon: Icons.crisis_alert_rounded, label: 'SOS', badgeCount: 0),
      (
        icon: Icons.forum_rounded,
        label: 'Feed',
        badgeCount: _unreadMessageIds.length,
      ),
      (icon: Icons.archive_rounded, label: 'Archive', badgeCount: 0),
      (icon: Icons.badge_rounded, label: 'Identity', badgeCount: 0),
      (icon: Icons.settings_rounded, label: 'Settings', badgeCount: 0),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/icon/app_icon.png',
                width: 34,
                height: 34,
                cacheWidth: 96,
                cacheHeight: 96,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.accent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.sos_rounded,
                    size: 19,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Offline SOS',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17 * scale,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        actions: [
          _buildHeaderCircleButton(
            colors: colors,
            tooltip: 'Reload / Rescan Mesh',
            onPressed: _reloading ? null : _restartMeshSession,
            child: _reloading
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.refresh_rounded,
                    size: 19,
                    color: colors.textPrimary,
                  ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _buildHeaderCircleButton(
              colors: colors,
              tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
              onPressed: widget.onToggleTheme,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, anim) => RotationTransition(
                  turns: Tween<double>(begin: 0.75, end: 1.0).animate(anim),
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  key: ValueKey<bool>(isDark),
                  size: 19,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Row(
        children: [
          if (useNavigationRail)
            NavigationRail(
              backgroundColor: colors.surface,
              selectedIndex: _mainTab,
              labelType: NavigationRailLabelType.all,
              minWidth: 76,
              onDestinationSelected: _handleMainTabSelection,
              selectedLabelTextStyle: TextStyle(
                color: colors.accent,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelTextStyle: TextStyle(
                color: colors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
              destinations: List.generate(navItems.length, (idx) {
                final item = navItems[idx];
                Widget iconFor(bool selected) => Tooltip(
                  message: item.label,
                  child: Container(
                    key: ValueKey<String>(
                      'nav_tab_${item.label.toLowerCase()}',
                    ),
                    width: 46,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? colors.accent : Colors.transparent,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          item.icon,
                          color: selected ? Colors.white : colors.textMuted,
                        ),
                        if (item.badgeCount > 0 && !selected)
                          Positioned(
                            top: 5,
                            right: 7,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.danger,
                                border: Border.all(
                                  color: colors.surface,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );

                return NavigationRailDestination(
                  icon: iconFor(false),
                  selectedIcon: iconFor(true),
                  label: Text(item.label),
                );
              }),
            ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: currentBody,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: useNavigationRail
          ? null
          : SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(navItems.length, (idx) {
                    final item = navItems[idx];
                    final selected = _mainTab == idx;
                    return Tooltip(
                      message: item.label,
                      child: Semantics(
                        label: item.label,
                        button: true,
                        selected: selected,
                        child: InkWell(
                          key: ValueKey<String>(
                            'nav_tab_${item.label.toLowerCase()}',
                          ),
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => _handleMainTabSelection(idx),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            width: 46,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected
                                  ? colors.accent
                                  : Colors.transparent,
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Icon(
                                  item.icon,
                                  size: 22,
                                  color: selected
                                      ? Colors.white
                                      : colors.textMuted,
                                ),
                                if (item.badgeCount > 0 && !selected)
                                  Positioned(
                                    top: 7,
                                    right: 8,
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: colors.danger,
                                        border: Border.all(
                                          color: colors.surface,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
    );
  }

  void _handleMainTabSelection(int idx) {
    if (idx == 1) {
      _unreadMessageIds.clear();
    }
    setState(() => _mainTab = idx);
    if (idx == 1) {
      unawaited(_maybePromptForMissedHistory());
    } else if (idx == 4) {
      unawaited(_showSettingsReminderOnce());
    }
  }

  Widget _buildHeaderCircleButton({
    required OfflineSosColors colors,
    required String tooltip,
    required VoidCallback? onPressed,
    required Widget child,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.surfaceElevated,
        shape: CircleBorder(side: BorderSide(color: colors.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(width: 38, height: 38, child: Center(child: child)),
        ),
      ),
    );
  }
}
