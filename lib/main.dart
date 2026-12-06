import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/models/sos_message.dart';
import 'core/models/tag_models.dart';
import 'core/network/mesh_router.dart';
import 'core/network/nearby_mesh_service.dart';
import 'core/services/mesh_foreground_service.dart';
import 'core/services/mesh_location_service.dart';
import 'core/services/mesh_notification_service.dart';
import 'core/storage/mesh_storage_repository.dart';
import 'core/storage/prefs_settings_repository.dart';
import 'features/archive/archive_tab.dart';
import 'features/emergency/emergency_tab.dart';
import 'features/identity/identity_tab.dart';
import 'features/messages/messages_tab.dart';
import 'features/settings/settings_tab.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OfflineSosApp());
}

class OfflineSosApp extends StatelessWidget {
  const OfflineSosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Offline SOS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF06080E),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFF2D55),
          secondary: Color(0xFF38BDF8),
          surface: Color(0xFF0E131F),
        ),
      ),
      home: const MeshHomeScreen(),
    );
  }
}

class MeshHomeScreen extends StatefulWidget {
  const MeshHomeScreen({super.key});

  @override
  State<MeshHomeScreen> createState() => _MeshHomeScreenState();
}

class _MeshHomeScreenState extends State<MeshHomeScreen>
    with WidgetsBindingObserver {
  static const String _prefTextScale = 'offline_sos_text_scale_v20';
  static const List<int> _retentionOptions = [3, 5, 7, 15, 30];

  static const List<String> _securityQuestions = [
    'What is your favorite food?',
    'What city were you born in?',
    'What was your childhood nickname?',
    'What is your favorite color?',
  ];

  static const List<MeshTagItem> _builtInTags = [
    MeshTagItem(
      name: 'SOS',
      subtitle: 'Emergency',
      icon: Icons.warning_amber_rounded,
      color: Color(0xFFFF2D55),
      sendAsAlert: true,
      isLocation: true,
    ),
    MeshTagItem(
      name: 'Medical',
      subtitle: 'Health/Med',
      icon: Icons.medical_services_rounded,
      color: Color(0xFFFF453A),
      sendAsAlert: true,
      isMedical: true,
    ),
    MeshTagItem(
      name: 'Help',
      subtitle: 'Assistance',
      icon: Icons.sos_rounded,
      color: Color(0xFFFF9F0A),
      sendAsAlert: true,
    ),
    MeshTagItem(
      name: 'Location',
      subtitle: 'GPS Pin',
      icon: Icons.location_on_rounded,
      color: Color(0xFF30D158),
      sendAsAlert: false,
      isLocation: true,
    ),
    MeshTagItem(
      name: 'Safe',
      subtitle: 'All Good',
      icon: Icons.verified_user_rounded,
      color: Color(0xFF32ADE6),
      sendAsAlert: false,
    ),
    MeshTagItem(
      name: 'Chat',
      subtitle: 'General',
      icon: Icons.chat_bubble_rounded,
      color: Color(0xFFBF5AF2),
      sendAsAlert: false,
    ),
  ];

  static const List<String> _defaultHomeSlots = [
    'Help',
    'Location',
    'Safe',
    'Chat',
  ];

  final MeshStorageRepository _storageRepository = PrefsMeshStorageRepository();
  final PrefsSettingsRepository _settingsRepository = PrefsSettingsRepository();
  final MeshForegroundService _foregroundService =
      const MeshForegroundService();
  final MeshNotificationService _notificationService =
      MeshNotificationService();
  final MeshLocationService _locationService = const MeshLocationService();
  late final NearbyMeshService _meshService;

  final TextEditingController _msgCtrl = TextEditingController();

  int _mainTab = 0;
  int _messagesSubTab = 1;
  String _selectedTagName = 'SOS';
  bool _sending = false;
  bool _meshActive = false;
  String? _lastSendTimeLabel;

  String _deviceName = 'OfflineNode';
  String _savedDeviceName = '';
  String _fallbackNodeId = 'NODE';

  String? _pinCode;
  String _securityQuestion = _securityQuestions.first;
  String _securityAnswer = '';
  bool _identityUnlocked = false;

  String _guardianName = '';
  String _guardianPhone = '';

  String _medName = '';
  String _medPhone = '';
  String _medParentPhone = '';
  String _medAddress = '';
  String _medIdName = '';
  String _medIdNumber = '';

  double _textScale = 1.0;
  String _notifMode = 'both';
  bool _backgroundModeEnabled = true;

  int _autoDeleteDays = 7;
  List<String> _editableHomeSlots = List<String>.from(_defaultHomeSlots);
  List<String> _selectedFilterTags = [];
  final Set<String> _selectedMessageIds = {};
  final Set<String> _selectedArchiveIds = {};

  final Map<String, String> _connectedPeers = {};
  String? _selectedTargetPeerId;

  final List<SosMessage> _allMessages = [];
  final Set<String> _seenIds = {};
  final Set<String> _deletedIds = {};
  final List<CustomTagEntry> _customTagEntries = [];
  final Map<String, bool> _tagAlertOverrides = {};
  final List<ExtraDetailEntry> _extraDetails = [];

  Timer? _syncTimer;
  Timer? _archiveSweepTimer;
  Timer? _meshWatchdogTimer;
  dynamic _lastPosition;
  int _duplicatesDropped = 0;
  bool _appInBackground = false;
  bool _pausedMeshForBackground = false;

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
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _syncTimer?.cancel();
    _archiveSweepTimer?.cancel();
    _meshWatchdogTimer?.cancel();
    _msgCtrl.dispose();
    unawaited(_meshService.stopAll());
    super.dispose();
  }

  void _log(String line) {
    debugPrint('[OfflineSOS] $line');
  }

  Future<void> _initApp() async {
    await _notificationService.initialize();
    await _loadDeviceName();
    await _loadSavedData();
    await _sweepExpiredArchives();
    await _syncForegroundServiceState();
    await _requestPermissionsAndStartMesh();

    _syncTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      unawaited(_syncMeshAlertsToPeer());
    });
    _archiveSweepTimer = Timer.periodic(const Duration(minutes: 15), (_) {
      unawaited(_sweepExpiredArchives());
    });
    _meshWatchdogTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      unawaited(_checkMeshWatchdog());
    });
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
        _deviceName = _normalizeDeviceName(
          model.isNotEmpty ? model : 'Android-$suffix',
        );
      } else if (Platform.isIOS) {
        final i = await info.iosInfo;
        final name = i.name.trim();
        _fallbackNodeId = 'IOS';
        _deviceName = _normalizeDeviceName(name.isNotEmpty ? name : 'iPhone');
      }
    } catch (_) {
      _fallbackNodeId = 'NODE';
      _deviceName = 'OfflineNode';
    }
  }

  List<MeshTagItem> _allAvailableTags() {
    final customItems = _customTagEntries.map(
      (c) => MeshTagItem(
        name: c.name,
        subtitle: 'Custom',
        defaultValue: c.value.trim().isEmpty ? null : c.value.trim(),
        icon: Icons.label_important_rounded,
        color: const Color(0xFF38BDF8),
        isCustom: true,
        sendAsAlert: c.sendAsAlert,
      ),
    );
    return [..._builtInTags, ...customItems];
  }

  MeshTagItem _tagFor(String name) {
    final all = _allAvailableTags();
    for (final t in all) {
      if (t.name.toLowerCase() == name.toLowerCase()) return t;
    }
    return _builtInTags.last;
  }

  bool _isAlertTag(String tagName) {
    if (_tagAlertOverrides.containsKey(tagName)) {
      return _tagAlertOverrides[tagName]!;
    }
    return _tagFor(tagName).sendAsAlert;
  }

  List<MeshTagItem> _emergencyGridTiles() {
    final slots = _editableHomeSlots.length >= 4
        ? _editableHomeSlots.take(4).toList()
        : List<String>.from(_defaultHomeSlots);
    return [
      _builtInTags[0],
      _builtInTags[1],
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
      _textScale = savedScale.clamp(0.90, 1.20);
      _savedDeviceName = settings.savedDeviceName;
      _pinCode = settings.pinCode;
      _securityQuestion = settings.securityQuestion;
      _securityAnswer = settings.securityAnswer;
      _guardianName = settings.guardianName;
      _guardianPhone = settings.guardianPhone;
      _medName = settings.medName;
      _medPhone = settings.medPhone;
      _medParentPhone = settings.medParentPhone;
      _medAddress = settings.medAddress;
      _medIdName = settings.medIdName;
      _medIdNumber = settings.medIdNumber;
      _editableHomeSlots = settings.editableHomeSlots;
      _notifMode = settings.notifMode;
      _backgroundModeEnabled = settings.backgroundModeEnabled;

      _customTagEntries
        ..clear()
        ..addAll(settings.customTagEntries);
      _tagAlertOverrides
        ..clear()
        ..addAll(settings.tagAlertOverrides);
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
    if (mounted) setState(() {});
    await _storageRepository.recordTombstonesAndPurge(
      newlyDeletedIds: targetSet,
      remainingMessages: _allMessages,
      autoDeleteDays: _autoDeleteDays,
    );
  }

  Future<void> _sweepExpiredArchives() async {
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

  bool _hasPinSet() =>
      _pinCode != null && RegExp(r'^\d{4}$').hasMatch(_pinCode!);

  Future<bool> _ensureIdentityUnlocked() async {
    if (!_hasPinSet() || _identityUnlocked) return true;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0E131F),
        title: const Text('Enter 4-Digit PIN'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 4,
          decoration: const InputDecoration(hintText: '4-digit PIN'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim() == _pinCode),
            child: const Text('Unlock'),
          ),
        ],
      ),
    );
    if (!mounted) return false;
    if (ok == true) {
      setState(() => _identityUnlocked = true);
      return true;
    }
    if (ok == false) {
      _showSnack('Incorrect PIN');
    }
    return false;
  }

  Future<void> _openSetOrChangePinDialog() async {
    if (_hasPinSet()) {
      final unlocked = await _ensureIdentityUnlocked();
      if (!unlocked) return;
    }
    if (!mounted) return;
    final pinCtrl = TextEditingController(text: _pinCode ?? '');
    final ansCtrl = TextEditingController(text: _securityAnswer);
    String selectedQ = _securityQuestion;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: const Color(0xFF0E131F),
          title: Text(_hasPinSet() ? 'Change 4-Digit PIN' : 'Set 4-Digit PIN'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: const InputDecoration(
                    labelText: '4-Digit PIN (0000-9999)',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: selectedQ,
                  dropdownColor: const Color(0xFF0E131F),
                  items: _securityQuestions
                      .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => selectedQ = v);
                  },
                  decoration: const InputDecoration(
                    labelText: 'Recovery Question',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ansCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Recovery Answer',
                  ),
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
              child: const Text('Save PIN'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final p = pinCtrl.text.trim();
      if (!RegExp(r'^\d{4}$').hasMatch(p)) {
        _showSnack('PIN must be exactly 4 digits');
        return;
      }
      final a = ansCtrl.text.trim();
      if (a.isEmpty) {
        _showSnack('Please enter a recovery answer');
        return;
      }
      await _settingsRepository.savePinAndRecovery(
        pin: p,
        question: selectedQ,
        answer: a,
      );
      if (mounted) {
        setState(() {
          _pinCode = p;
          _securityQuestion = selectedQ;
          _securityAnswer = a;
          _identityUnlocked = true;
        });
      }
      _showSnack('4-digit PIN saved');
    }
  }

  Future<void> _openForgotPinDialog() async {
    if (!_hasPinSet()) return;
    final ansCtrl = TextEditingController();
    final newPinCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0E131F),
        title: const Text('Reset PIN via Security Question'),
        content: Column(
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
          _identityUnlocked = true;
        });
      }
      _showSnack('PIN reset successful');
    }
  }

  Future<void> _openEditOwnerAndDetailsDialog() async {
    final unlocked = await _ensureIdentityUnlocked();
    if (!unlocked) return;
    if (!mounted) return;

    final nameCtrl = TextEditingController(text: _savedDeviceName);
    final medNameCtrl = TextEditingController(text: _medName);
    final medPhoneCtrl = TextEditingController(text: _medPhone);
    final medParentCtrl = TextEditingController(text: _medParentPhone);
    final medAddrCtrl = TextEditingController(text: _medAddress);
    final medIdNameCtrl = TextEditingController(text: _medIdName);
    final medIdNumCtrl = TextEditingController(text: _medIdNumber);
    final extras = _extraDetails
        .map((e) => ExtraDetailEntry(label: e.label, value: e.value))
        .toList();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: const Color(0xFF0E131F),
          title: const Text('Edit Owner & Personal/Medical Info'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Device / Owner Display Name',
                  ),
                ),
                TextField(
                  controller: medNameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                TextField(
                  controller: medPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                TextField(
                  controller: medParentCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Emergency / Parent Phone',
                  ),
                ),
                TextField(
                  controller: medAddrCtrl,
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
                TextField(
                  controller: medIdNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ID Type (e.g. Blood Group / ID)',
                  ),
                ),
                TextField(
                  controller: medIdNumCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ID / Medical Note',
                  ),
                ),
                const SizedBox(height: 10),
                ...List.generate(extras.length, (i) {
                  final lCtrl = TextEditingController(text: extras[i].label);
                  final vCtrl = TextEditingController(text: extras[i].value);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: lCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Label',
                            ),
                            onChanged: (v) => extras[i] = ExtraDetailEntry(
                              label: v,
                              value: extras[i].value,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: vCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Value',
                            ),
                            onChanged: (v) => extras[i] = ExtraDetailEntry(
                              label: extras[i].label,
                              value: v,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => setLocal(() => extras.removeAt(i)),
                        ),
                      ],
                    ),
                  );
                }),
                TextButton.icon(
                  onPressed: () => setLocal(
                    () => extras.add(
                      const ExtraDetailEntry(label: '', value: ''),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Extra Field'),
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
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final cleanName = _normalizeDeviceName(nameCtrl.text);
      final cleanExtras = extras
          .where((e) => e.label.trim().isNotEmpty || e.value.trim().isNotEmpty)
          .map(
            (e) =>
                ExtraDetailEntry(label: e.label.trim(), value: e.value.trim()),
          )
          .toList();

      await _settingsRepository.saveOwnerAndPersonalDetails(
        deviceName: cleanName,
        medName: medNameCtrl.text.trim(),
        medPhone: medPhoneCtrl.text.trim(),
        medParentPhone: medParentCtrl.text.trim(),
        medAddress: medAddrCtrl.text.trim(),
        medIdName: medIdNameCtrl.text.trim(),
        medIdNumber: medIdNumCtrl.text.trim(),
        extraDetails: cleanExtras,
      );

      if (mounted) {
        setState(() {
          _savedDeviceName = cleanName;
          _medName = medNameCtrl.text.trim();
          _medPhone = medPhoneCtrl.text.trim();
          _medParentPhone = medParentCtrl.text.trim();
          _medAddress = medAddrCtrl.text.trim();
          _medIdName = medIdNameCtrl.text.trim();
          _medIdNumber = medIdNumCtrl.text.trim();
          _extraDetails
            ..clear()
            ..addAll(cleanExtras);
        });
      }
      _showSnack('Identity & medical details updated');
      if (_meshActive) {
        await _requestPermissionsAndStartMesh();
      }
    }
  }

  Future<void> _openEditGuardianDialog() async {
    final unlocked = await _ensureIdentityUnlocked();
    if (!unlocked) return;
    if (!mounted) return;

    final gNameCtrl = TextEditingController(text: _guardianName);
    final gPhoneCtrl = TextEditingController(text: _guardianPhone);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0E131F),
        title: const Text('Guardian Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: gNameCtrl,
              decoration: const InputDecoration(labelText: 'Guardian Name'),
            ),
            TextField(
              controller: gPhoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Guardian Phone'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final gn = gNameCtrl.text.trim();
      final gp = gPhoneCtrl.text.trim();
      await _settingsRepository.saveGuardian(name: gn, phone: gp);
      if (mounted) {
        setState(() {
          _guardianName = gn;
          _guardianPhone = gp;
        });
      }
      _showSnack('Guardian saved');
    }
  }

  Future<void> _clearGuardian() async {
    final unlocked = await _ensureIdentityUnlocked();
    if (!unlocked) return;
    await _settingsRepository.clearGuardian();
    if (mounted) {
      setState(() {
        _guardianName = '';
        _guardianPhone = '';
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
        _extraDetails.clear();
      });
    }
    _showSnack('Personal/medical details cleared');
  }

  Future<void> _requestPermissionsAndStartMesh() async {
    try {
      if (Platform.isAndroid) {
        await [
          Permission.bluetoothScan,
          Permission.bluetoothAdvertise,
          Permission.bluetoothConnect,
          Permission.nearbyWifiDevices,
          Permission.locationWhenInUse,
          Permission.notification,
        ].request();
      }
      await _startMesh();
    } catch (e) {
      _log('Permission/mesh start error: $e');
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
      if (mounted) {
        setState(() => _meshActive = true);
      }
      await _syncForegroundServiceState();
      await _syncMeshAlertsToPeer();
    } catch (e) {
      _log('startMesh error: $e');
      if (mounted) setState(() => _meshActive = false);
    }
  }

  void _handlePeerConnected(String endpointId, String peerLabel) {
    if (!mounted) return;
    setState(() {
      _connectedPeers[endpointId] = peerLabel;
      _meshActive = true;
    });
    unawaited(_syncForegroundServiceState());
    unawaited(_syncMeshAlertsToPeer());
  }

  void _handlePeerDisconnected(String endpointId) {
    if (!mounted) return;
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
      final incoming = SosMessage.fromBytes(bytes);
      if (incoming == null || incoming.messageId.isEmpty) return;

      final decision = MeshRouter.evaluateIncoming(
        message: incoming,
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

      _seenIds.add(incoming.messageId);

      if (decision.shouldDeliverLocally) {
        _allMessages.insert(0, incoming);
        if (mounted) setState(() {});
        unawaited(_saveMessages());
        unawaited(
          _notificationService.showForIncomingMessage(
            message: incoming,
            notifMode: _notifMode,
          ),
        );
      }

      if (decision.forwardedMessage != null) {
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

  Future<int> _relayToConnectedPeers(
    SosMessage msg, {
    String? excludeEndpointId,
  }) async {
    final payloadBytes = msg.toBytes();
    final targets = _connectedPeers.keys
        .where((id) => id != excludeEndpointId)
        .toList();
    int successCount = 0;
    for (final peerId in targets) {
      try {
        await _meshService.sendBytes(peerId, payloadBytes);
        successCount++;
      } catch (e) {
        _log('Relay send error to $peerId: $e');
      }
    }
    return successCount;
  }

  Future<void> _syncMeshAlertsToPeer() async {
    if (_connectedPeers.isEmpty) return;
    final items = _allMessages.take(25).toList();
    for (final msg in items) {
      final prepared = MeshRouter.preparePeerSyncForward(
        message: msg,
        connectedPeerCount: _connectedPeers.length,
        deletedIds: _deletedIds,
      );
      if (prepared != null) {
        await _relayToConnectedPeers(prepared);
      }
    }
  }

  String _buildMedicalSummary() {
    final parts = <String>[];
    if (_medName.isNotEmpty) parts.add('Name: $_medName');
    if (_medPhone.isNotEmpty) parts.add('Phone: $_medPhone');
    if (_medParentPhone.isNotEmpty) parts.add('Emergency: $_medParentPhone');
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
      final customText = _msgCtrl.text.trim();
      final isAlert = _isAlertTag(tag.name);

      final baseParts = <String>[];
      if (tag.defaultValue != null && tag.defaultValue!.trim().isNotEmpty) {
        baseParts.add(tag.defaultValue!.trim());
      }
      if (customText.isNotEmpty) {
        baseParts.add(customText);
      }
      if (tag.isMedical) {
        final med = _buildMedicalSummary();
        if (med.isNotEmpty) baseParts.add(med);
      }
      if (baseParts.isEmpty) {
        baseParts.add('${tag.name} alert');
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
        deliveryStatus: useDirect ? 'Sending Direct...' : 'Broadcasting...',
      );

      _seenIds.add(msg.messageId);
      _allMessages.insert(0, msg);
      _msgCtrl.clear();

      final hh = now.hour.toString().padLeft(2, '0');
      final mm = now.minute.toString().padLeft(2, '0');

      if (mounted) {
        setState(() {
          _lastSendTimeLabel = useDirect
              ? 'Direct sent to $targetPeerLabel at $hh:$mm'
              : 'Broadcast at $hh:$mm';
        });
      }

      int relayedCount = 0;
      bool directSent = false;

      final payloadBytes = msg.toBytes();
      if (useDirect && _selectedTargetPeerId != null) {
        try {
          await _meshService.sendBytes(_selectedTargetPeerId!, payloadBytes);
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
            : 'Direct Send Failed';
      } else {
        statusText = relayedCount > 0
            ? 'Relayed to $relayedCount peer${relayedCount == 1 ? '' : 's'}'
            : 'Queued (0 peers reachable)';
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

  Future<void> _openSlotPicker(int slotIdx) async {
    final available = _allAvailableTags();
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: const Color(0xFF0E131F),
        title: Text('Choose Tag for Slot ${slotIdx + 1}'),
        children: available
            .map(
              (t) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, t.name),
                child: Row(
                  children: [
                    Icon(t.icon, size: 18, color: t.color),
                    const SizedBox(width: 10),
                    Text(t.name),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
    if (picked != null && slotIdx >= 0 && slotIdx < _editableHomeSlots.length) {
      final updated = List<String>.from(_editableHomeSlots);
      updated[slotIdx] = picked;
      await _settingsRepository.saveSlotTags(updated);
      if (mounted) setState(() => _editableHomeSlots = updated);
    }
  }

  Future<void> _openDirectDeviceMenu() async {
    if (_connectedPeers.isEmpty) {
      _showSnack('No connected mesh peers nearby');
      return;
    }
    final picked = await showDialog<String?>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: const Color(0xFF0E131F),
        title: const Text('Select Direct Peer'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Broadcast to Mesh (All Peers)'),
          ),
          ..._connectedPeers.entries.map(
            (e) => SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, e.key),
              child: Text('${e.value} (${e.key})'),
            ),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() => _selectedTargetPeerId = picked);
  }

  Future<void> _openFilterMenu() async {
    final tags = _allAvailableTags().map((t) => t.name).toList();
    final temp = Set<String>.from(_selectedFilterTags);

    final applied = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: const Color(0xFF0E131F),
          title: const Text('Filter by Tags'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: tags
                  .map(
                    (name) => CheckboxListTile(
                      value: temp.contains(name),
                      title: Text(name),
                      onChanged: (v) {
                        setLocal(() {
                          if (v == true) {
                            temp.add(name);
                          } else {
                            temp.remove(name);
                          }
                        });
                      },
                    ),
                  )
                  .toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                temp.clear();
                Navigator.pop(ctx, true);
              },
              child: const Text('Clear'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );

    if (applied == true && mounted) {
      setState(() => _selectedFilterTags = temp.toList());
    }
  }

  Future<void> _openCategoryArchiveSheet() async {
    final activeForSubTab = _allMessages
        .where((m) => !m.isArchived && m.isAlertItem == (_messagesSubTab == 1))
        .toList();
    final counts = <String, int>{};
    for (final m in activeForSubTab) {
      counts[m.category] = (counts[m.category] ?? 0) + 1;
    }
    if (counts.isEmpty) return;

    final chosenCat = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: const Color(0xFF0E131F),
        title: const Text('Archive Entire Category'),
        children: counts.entries
            .map(
              (e) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, e.key),
                child: Text('${e.key} (${e.value})'),
              ),
            )
            .toList(),
      ),
    );

    if (chosenCat != null) {
      final ids = activeForSubTab
          .where((m) => m.category == chosenCat)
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
    if (mounted) setState(() {});
    await _saveMessages();
  }

  Future<void> _openAddOrEditTagDialog({MeshTagItem? existing}) async {
    final unlocked = await _ensureIdentityUnlocked();
    if (!unlocked) return;
    if (!mounted) return;

    final isBuiltIn =
        existing != null && _builtInTags.any((b) => b.name == existing.name);
    final existingCustom = existing == null || isBuiltIn
        ? null
        : _customTagEntries.cast<CustomTagEntry?>().firstWhere(
            (c) => c?.name == existing.name,
            orElse: () => null,
          );

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final defCtrl = TextEditingController(
      text: existingCustom?.value ?? existing?.defaultValue ?? '',
    );
    bool isAlert = existing != null ? _isAlertTag(existing.name) : false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: const Color(0xFF0E131F),
          title: Text(
            existing == null ? 'Add Custom Tag' : 'Edit ${existing.name}',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isBuiltIn)
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Tag Name'),
                  ),
                TextField(
                  controller: defCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Default Broadcast Text (Optional)',
                  ),
                ),
                SwitchListTile(
                  value: isAlert,
                  title: const Text('Route to Alerts tab'),
                  onChanged: (v) => setLocal(() => isAlert = v),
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
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;

    if (isBuiltIn) {
      _tagAlertOverrides[existing.name] = isAlert;
      await _settingsRepository.saveTagAlertMap(_tagAlertOverrides);
      if (mounted) setState(() {});
      return;
    }

    final cleanName = nameCtrl.text.trim();
    if (cleanName.isEmpty) {
      _showSnack('Tag name cannot be empty');
      return;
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
      _customTagEntries.add(newEntry);
    }

    _tagAlertOverrides[cleanName] = isAlert;
    await _settingsRepository.saveCustomTags(_customTagEntries);
    await _settingsRepository.saveTagAlertMap(_tagAlertOverrides);
    if (mounted) setState(() {});
  }

  Future<void> _deleteCustomTag(MeshTagItem tag) async {
    final unlocked = await _ensureIdentityUnlocked();
    if (!unlocked) return;
    _customTagEntries.removeWhere((c) => c.name == tag.name);
    _tagAlertOverrides.remove(tag.name);
    if (_selectedTagName == tag.name) {
      _selectedTagName = 'SOS';
    }
    await _settingsRepository.saveCustomTags(_customTagEntries);
    await _settingsRepository.saveTagAlertMap(_tagAlertOverrides);
    if (mounted) setState(() {});
  }

  Widget _buildEntryCard(
    SosMessage item,
    double scale, {
    bool allowArchiveSelection = false,
    bool showMessageSelection = false,
    int repeatCount = 1,
  }) {
    final tag = _tagFor(item.category);
    final selected = allowArchiveSelection
        ? _selectedArchiveIds.contains(item.messageId)
        : _selectedMessageIds.contains(item.messageId);

    final dt = item.parsedTime.toLocal();
    final timeLabel =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0E131F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? const Color(0xFF38BDF8) : Colors.white12,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showMessageSelection || allowArchiveSelection)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Checkbox(
                value: selected,
                onChanged: (v) {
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
              ),
            ),
          Icon(tag.icon, size: 18, color: tag.color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.senderNode,
                        style: TextStyle(
                          fontSize: 12.5 * scale,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (repeatCount > 1) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A2338),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '×$repeatCount',
                          style: TextStyle(
                            fontSize: 10.5 * scale,
                            color: const Color(0xFF38BDF8),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      '$timeLabel • H${item.hopCount} • ${item.deliveryStatus}',
                      style: TextStyle(
                        fontSize: 11 * scale,
                        color: Colors.white54,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.text,
                  style: TextStyle(fontSize: 13 * scale, color: Colors.white),
                ),
              ],
            ),
          ),
          if (allowArchiveSelection) ...[
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => _toggleArchiveItem(item.messageId, archive: false),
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
              onTap: () => _permanentlyDeleteMessageIds([item.messageId]),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: Color(0xFFFF453A),
                ),
              ),
            ),
          ] else
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => _toggleArchiveItem(item.messageId, archive: true),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  Icons.archive_outlined,
                  size: 17,
                  color: Colors.white60,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scale = _textScale;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    final activeAlertsList = _allMessages
        .where((m) => !m.isArchived && m.isAlertItem)
        .toList();
    final activeMessagesList = _allMessages
        .where((m) => !m.isArchived && !m.isAlertItem)
        .toList();
    final archivedItems = _allMessages.where((m) => m.isArchived).toList();

    final titles = [
      'Offline SOS Mesh',
      'Mesh Feed',
      'Archive',
      'Identity & Medical',
      'Settings',
    ];

    Widget currentBody;
    switch (_mainTab) {
      case 0:
        currentBody = EmergencyTabView(
          scale: scale,
          bottomInset: bottomInset,
          activeTag: _tagFor(_selectedTagName),
          tiles: _emergencyGridTiles(),
          selectedTagName: _selectedTagName,
          selectedTargetPeerId: _selectedTargetPeerId,
          connectedPeers: _connectedPeers,
          meshActive: _meshActive,
          sending: _sending,
          lastSendTimeLabel: _lastSendTimeLabel,
          messageController: _msgCtrl,
          onSelectTag: (name) => setState(() => _selectedTagName = name),
          onOpenSlotPicker: _openSlotPicker,
          onOpenDirectDeviceMenu: _openDirectDeviceMenu,
          onClearDirectTarget: () =>
              setState(() => _selectedTargetPeerId = null),
          onSend:
              ({
                required bool attachLocation,
                required bool forceMeshBroadcast,
              }) => _sendSos(
                attachLocation: attachLocation,
                forceMeshBroadcast: forceMeshBroadcast,
              ),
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
          tagFor: _tagFor,
          buildEntryCard: _buildEntryCard,
          onSubTabChanged: (sub) => setState(() => _messagesSubTab = sub),
          onOpenFilterMenu: _openFilterMenu,
          onOpenCategoryArchiveSheet: _openCategoryArchiveSheet,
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
          archivedItems: archivedItems,
          selectedArchiveIds: _selectedArchiveIds,
          tagFor: _tagFor,
          buildEntryCard: _buildEntryCard,
          onChangeRetentionDays: (days) async {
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
          onDeleteArchiveIds: _permanentlyDeleteMessageIds,
        );
        break;
      case 3:
        currentBody = IdentityTabView(
          scale: scale,
          bottomInset: bottomInset,
          pinCode: _pinCode,
          identityUnlocked: _identityUnlocked,
          effectiveDisplayName: _effectiveDisplayName(),
          fallbackNodeId: _fallbackNodeId,
          savedDeviceName: _savedDeviceName,
          guardianName: _guardianName,
          guardianPhone: _guardianPhone,
          medName: _medName,
          medPhone: _medPhone,
          medParentPhone: _medParentPhone,
          medAddress: _medAddress,
          medIdName: _medIdName,
          medIdNumber: _medIdNumber,
          extraDetails: _extraDetails,
          onSetOrChangePin: _openSetOrChangePinDialog,
          onLockNow: () => setState(() => _identityUnlocked = false),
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
          notifMode: _notifMode,
          backgroundModeEnabled: _backgroundModeEnabled,
          textScale: _textScale,
          allTags: _allAvailableTags(),
          builtInTagNames: _builtInTags.map((b) => b.name).toList(),
          isAlertTag: _isAlertTag,
          onChangeNotifMode: (mode) async {
            setState(() => _notifMode = mode);
            await _settingsRepository.saveNotifMode(mode);
          },
          onToggleBackgroundMode: (val) async {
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
            final rounded = double.parse(val.toStringAsFixed(2));
            setState(() => _textScale = rounded);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setDouble(_prefTextScale, rounded);
          },
          onSetTagAlertOverride: (tagName, value) async {
            _tagAlertOverrides[tagName] = value;
            await _settingsRepository.saveTagAlertMap(_tagAlertOverrides);
            if (mounted) setState(() {});
          },
          onEditTag: (tag) => _openAddOrEditTagDialog(existing: tag),
          onDeleteCustomTag: _deleteCustomTag,
          onAddCustomTag: () => _openAddOrEditTagDialog(),
        );
        break;
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E17),
        title: Text(
          titles[_mainTab],
          style: TextStyle(fontSize: 16 * scale, fontWeight: FontWeight.bold),
        ),
        actions: [
          if (_duplicatesDropped > 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(
                  'Dedup: $_duplicatesDropped',
                  style: TextStyle(fontSize: 11 * scale, color: Colors.white54),
                ),
              ),
            ),
        ],
      ),
      body: currentBody,
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF0A0E17),
        selectedItemColor: const Color(0xFFFF2D55),
        unselectedItemColor: Colors.white54,
        currentIndex: _mainTab,
        onTap: (idx) {
          if (_mainTab == 3 && idx != 3 && _hasPinSet()) {
            _identityUnlocked = false;
          }
          setState(() => _mainTab = idx);
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.sos_rounded), label: 'SOS'),
          BottomNavigationBarItem(
            icon: Icon(Icons.forum_rounded),
            label: 'Feed',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.archive_rounded),
            label: 'Archive',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.badge_rounded),
            label: 'Identity',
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
