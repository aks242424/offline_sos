import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/tag_models.dart';

class MeshSettingsSnapshot {
  final String savedDeviceName;
  final String? pinCode;
  final String securityQuestion;
  final String securityAnswer;
  final int pinLockDurationSeconds;
  final int pinFailedAttempts;
  final int pinLockedUntilMs;
  final String guardianName;
  final String guardianPhone;
  final String guardianRelationship;
  final String medName;
  final String medPhone;
  final String medParentPhone;
  final String medAddress;
  final String medIdName;
  final String medIdNumber;
  final String medBloodGroup;
  final String medAllergies;
  final String medConditions;
  final String medMedications;
  final String medNotes;
  final List<String> editableHomeSlots;
  final String notifMode;
  final bool backgroundModeEnabled;
  final String feedAlertTheme;
  final String feedChatTheme;
  final List<CustomTagEntry> customTagEntries;
  final Map<String, bool> tagAlertOverrides;
  final Map<String, String> tagDefaultTextOverrides;
  final List<ExtraDetailEntry> extraDetails;

  const MeshSettingsSnapshot({
    required this.savedDeviceName,
    required this.pinCode,
    required this.securityQuestion,
    required this.securityAnswer,
    this.pinLockDurationSeconds =
        PrefsSettingsRepository.defaultPinLockDurationSeconds,
    this.pinFailedAttempts = 0,
    this.pinLockedUntilMs = 0,
    required this.guardianName,
    required this.guardianPhone,
    this.guardianRelationship = '',
    required this.medName,
    required this.medPhone,
    required this.medParentPhone,
    required this.medAddress,
    required this.medIdName,
    required this.medIdNumber,
    required this.medBloodGroup,
    required this.medAllergies,
    required this.medConditions,
    this.medMedications = '',
    this.medNotes = '',
    required this.editableHomeSlots,
    required this.notifMode,
    required this.backgroundModeEnabled,
    this.feedAlertTheme = 'crimson',
    this.feedChatTheme = 'ocean',
    required this.customTagEntries,
    required this.tagAlertOverrides,
    required this.tagDefaultTextOverrides,
    required this.extraDetails,
  });
}

class PrefsSettingsRepository {
  static const int maxPinAttempts = 5;
  static const int defaultPinLockDurationSeconds = 60;
  static const List<int> pinLockDurationOptions = [30, 60, 300, 900, 1800];

  static const String _prefDeviceName = 'offline_sos_device_name_v20';
  static const String _prefPinCode = 'offline_sos_4digit_pin_v20';
  static const String _prefSecQuestion = 'offline_sos_sec_question_v20';
  static const String _prefSecAnswer = 'offline_sos_sec_answer_v20';
  static const String _prefPinLockDurationSeconds =
      'offline_sos_pin_lock_duration_sec_v1';
  static const String _prefPinFailedAttempts =
      'offline_sos_pin_failed_attempts_v1';
  static const String _prefPinLockedUntilMs =
      'offline_sos_pin_locked_until_ms_v1';
  static const String _prefCustomTagEntries =
      'offline_sos_custom_tag_entries_v20';
  static const String _prefTagAlertMap = 'offline_sos_tag_alert_map_v20';
  static const String _prefTagDefaultTextMap =
      'offline_sos_tag_default_text_map_v1';
  static const String _prefSlotTags = 'offline_sos_slot_tags_v20';
  static const String _prefExtraDetails = 'offline_sos_extra_details_v20';
  static const String _prefGuardianName =
      'offline_sos_single_guardian_name_v20';
  static const String _prefGuardianPhone =
      'offline_sos_single_guardian_phone_v20';
  static const String _prefGuardianRelationship =
      'offline_sos_single_guardian_rel_v1';
  static const String _prefMedName = 'offline_sos_med_name_v20';
  static const String _prefMedPhone = 'offline_sos_med_phone_v20';
  static const String _prefMedParentPhone = 'offline_sos_med_parent_phone_v20';
  static const String _prefMedAddress = 'offline_sos_med_address_v20';
  static const String _prefMedIdName = 'offline_sos_med_id_name_v20';
  static const String _prefMedIdNumber = 'offline_sos_med_id_number_v20';
  static const String _prefMedBloodGroup = 'offline_sos_med_blood_group_v1';
  static const String _prefMedAllergies = 'offline_sos_med_allergies_v1';
  static const String _prefMedConditions = 'offline_sos_med_conditions_v1';
  static const String _prefMedMedications = 'offline_sos_med_medications_v1';
  static const String _prefMedNotes = 'offline_sos_med_notes_v1';
  static const String _prefNotifMode = 'offline_sos_notif_mode_v21';
  static const String _prefBackgroundMode = 'offline_sos_bg_mode_v21';
  static const String _prefFeedAlertTheme = 'offline_sos_feed_alert_theme_v1';
  static const String _prefFeedChatTheme = 'offline_sos_feed_chat_theme_v1';

  Future<MeshSettingsSnapshot> loadSettings({
    required List<String> allowedSecurityQuestions,
    required List<String> defaultHomeSlots,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final savedName = (prefs.getString(_prefDeviceName) ?? '').trim();
    final savedPin = prefs.getString(_prefPinCode);
    final savedQ = prefs.getString(_prefSecQuestion);
    final savedA = prefs.getString(_prefSecAnswer) ?? '';
    final savedTagList =
        prefs.getStringList(_prefCustomTagEntries) ?? const <String>[];
    final rawAlertMap = prefs.getString(_prefTagAlertMap);
    final rawDefaultTextMap = prefs.getString(_prefTagDefaultTextMap);
    final savedSlots = prefs.getStringList(_prefSlotTags);
    final savedExtraList =
        prefs.getStringList(_prefExtraDetails) ?? const <String>[];
    final savedGName = prefs.getString(_prefGuardianName) ?? '';
    final savedGPhone = prefs.getString(_prefGuardianPhone) ?? '';
    final savedGRel = prefs.getString(_prefGuardianRelationship) ?? '';
    final savedNotif = prefs.getString(_prefNotifMode) ?? 'both';
    final savedBg = prefs.getBool(_prefBackgroundMode) ?? false;
    final savedAlertTheme = prefs.getString(_prefFeedAlertTheme) ?? 'crimson';
    final savedChatTheme = prefs.getString(_prefFeedChatTheme) ?? 'ocean';

    final parsedTags = <CustomTagEntry>[];
    for (final raw in savedTagList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final entry = CustomTagEntry.fromJson(decoded);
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

    final parsedDefaultTextMap = <String, String>{};
    if (rawDefaultTextMap != null && rawDefaultTextMap.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawDefaultTextMap);
        if (decoded is Map<String, dynamic>) {
          for (final e in decoded.entries) {
            if (e.value is String) {
              parsedDefaultTextMap[e.key] = e.value as String;
            }
          }
        }
      } catch (_) {}
    }

    final parsedExtras = <ExtraDetailEntry>[];
    for (final raw in savedExtraList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final entry = ExtraDetailEntry.fromJson(decoded);
          if (entry.label.trim().isNotEmpty || entry.value.trim().isNotEmpty) {
            parsedExtras.add(entry);
          }
        }
      } catch (_) {}
    }

    return MeshSettingsSnapshot(
      savedDeviceName: savedName,
      pinCode: (savedPin != null && RegExp(r'^\d{4}$').hasMatch(savedPin))
          ? savedPin
          : null,
      securityQuestion:
          (savedQ != null && allowedSecurityQuestions.contains(savedQ))
          ? savedQ
          : allowedSecurityQuestions.first,
      securityAnswer: savedA,
      pinLockDurationSeconds: (prefs.getInt(_prefPinLockDurationSeconds) ??
              defaultPinLockDurationSeconds)
          .clamp(15, 86400),
      pinFailedAttempts: (prefs.getInt(_prefPinFailedAttempts) ?? 0).clamp(
        0,
        999,
      ),
      pinLockedUntilMs: prefs.getInt(_prefPinLockedUntilMs) ?? 0,
      guardianName: savedGName,
      guardianPhone: savedGPhone,
      guardianRelationship: savedGRel,
      medName: prefs.getString(_prefMedName) ?? '',
      medPhone: prefs.getString(_prefMedPhone) ?? '',
      medParentPhone: prefs.getString(_prefMedParentPhone) ?? '',
      medAddress: prefs.getString(_prefMedAddress) ?? '',
      medIdName: prefs.getString(_prefMedIdName) ?? '',
      medIdNumber: prefs.getString(_prefMedIdNumber) ?? '',
      medBloodGroup: prefs.getString(_prefMedBloodGroup) ?? '',
      medAllergies: prefs.getString(_prefMedAllergies) ?? '',
      medConditions: prefs.getString(_prefMedConditions) ?? '',
      medMedications: prefs.getString(_prefMedMedications) ?? '',
      medNotes: prefs.getString(_prefMedNotes) ?? '',
      editableHomeSlots: (savedSlots != null && savedSlots.length >= 4)
          ? savedSlots.take(4).toList()
          : List<String>.from(defaultHomeSlots),
      notifMode: ['both', 'alerts', 'messages', 'off'].contains(savedNotif)
          ? savedNotif
          : 'both',
      backgroundModeEnabled: savedBg,
      feedAlertTheme: savedAlertTheme,
      feedChatTheme: savedChatTheme,
      customTagEntries: parsedTags,
      tagAlertOverrides: parsedAlertMap,
      tagDefaultTextOverrides: parsedDefaultTextMap,
      extraDetails: parsedExtras,
    );
  }

  Future<void> saveNotifMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefNotifMode, mode);
  }

  Future<void> saveBackgroundMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefBackgroundMode, enabled);
  }

  Future<void> saveFeedAlertTheme(String themeId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefFeedAlertTheme, themeId);
  }

  Future<void> saveFeedChatTheme(String themeId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefFeedChatTheme, themeId);
  }

  Future<void> saveSlotTags(List<String> slots) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefSlotTags, slots);
  }

  Future<void> saveTagAlertMap(Map<String, bool> map) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefTagAlertMap, jsonEncode(map));
  }

  Future<void> saveTagDefaultTextMap(Map<String, String> map) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefTagDefaultTextMap, jsonEncode(map));
  }

  Future<void> saveCustomTags(List<CustomTagEntry> tags) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = tags.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_prefCustomTagEntries, encoded);
  }

  Future<void> saveExtraDetails(List<ExtraDetailEntry> extras) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = extras.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_prefExtraDetails, encoded);
  }

  Future<void> savePinAndRecovery({
    required String pin,
    required String question,
    required String answer,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefPinCode, pin);
    await prefs.setString(_prefSecQuestion, question);
    await prefs.setString(_prefSecAnswer, answer);
    await prefs.setInt(_prefPinFailedAttempts, 0);
    await prefs.setInt(_prefPinLockedUntilMs, 0);
  }

  Future<void> savePinLockDurationSeconds(int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefPinLockDurationSeconds, seconds.clamp(15, 86400));
  }

  Future<void> savePinLockState({
    required int failedAttempts,
    required int lockedUntilMs,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefPinFailedAttempts, failedAttempts);
    await prefs.setInt(_prefPinLockedUntilMs, lockedUntilMs);
  }

  Future<void> resetPin(String newPin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefPinCode, newPin);
    await prefs.setInt(_prefPinFailedAttempts, 0);
    await prefs.setInt(_prefPinLockedUntilMs, 0);
  }

  Future<void> clearPin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefPinCode);
    await prefs.remove(_prefSecAnswer);
    await prefs.remove(_prefPinFailedAttempts);
    await prefs.remove(_prefPinLockedUntilMs);
  }

  Future<void> saveOwnerAndPersonalDetails({
    required String deviceName,
    required String medName,
    required String medPhone,
    required String medParentPhone,
    required String medAddress,
    required String medIdName,
    required String medIdNumber,
    required String medBloodGroup,
    required String medAllergies,
    required String medConditions,
    String medMedications = '',
    String medNotes = '',
    required List<ExtraDetailEntry> extraDetails,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefDeviceName, deviceName);
    await prefs.setString(_prefMedName, medName);
    await prefs.setString(_prefMedPhone, medPhone);
    await prefs.setString(_prefMedParentPhone, medParentPhone);
    await prefs.setString(_prefMedAddress, medAddress);
    await prefs.setString(_prefMedIdName, medIdName);
    await prefs.setString(_prefMedIdNumber, medIdNumber);
    await prefs.setString(_prefMedBloodGroup, medBloodGroup);
    await prefs.setString(_prefMedAllergies, medAllergies);
    await prefs.setString(_prefMedConditions, medConditions);
    await prefs.setString(_prefMedMedications, medMedications);
    await prefs.setString(_prefMedNotes, medNotes);
    await saveExtraDetails(extraDetails);
  }

  Future<void> clearPersonalDetails() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefMedName);
    await prefs.remove(_prefMedPhone);
    await prefs.remove(_prefMedParentPhone);
    await prefs.remove(_prefMedAddress);
    await prefs.remove(_prefMedIdName);
    await prefs.remove(_prefMedIdNumber);
    await prefs.remove(_prefMedBloodGroup);
    await prefs.remove(_prefMedAllergies);
    await prefs.remove(_prefMedConditions);
    await prefs.remove(_prefMedMedications);
    await prefs.remove(_prefMedNotes);
    await prefs.remove(_prefExtraDetails);
  }

  Future<void> saveGuardian({
    required String name,
    required String phone,
    String relationship = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefGuardianName, name);
    await prefs.setString(_prefGuardianPhone, phone);
    await prefs.setString(_prefGuardianRelationship, relationship);
  }

  Future<void> clearGuardian() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefGuardianName);
    await prefs.remove(_prefGuardianPhone);
    await prefs.remove(_prefGuardianRelationship);
  }
}
