import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:offline_sos/core/storage/prefs_settings_repository.dart';

void main() {
  const allowedSecurityQuestions = ['What is your favorite color?'];
  const defaultHomeSlots = ['SOS', 'Medical', 'Trapped', 'Supplies'];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('background mode defaults to off', () async {
    final settings = await PrefsSettingsRepository().loadSettings(
      allowedSecurityQuestions: allowedSecurityQuestions,
      defaultHomeSlots: defaultHomeSlots,
    );

    expect(settings.backgroundModeEnabled, isFalse);
  });

  test('keeps an explicitly saved background mode preference', () async {
    SharedPreferences.setMockInitialValues({'offline_sos_bg_mode_v21': true});

    final settings = await PrefsSettingsRepository().loadSettings(
      allowedSecurityQuestions: allowedSecurityQuestions,
      defaultHomeSlots: defaultHomeSlots,
    );

    expect(settings.backgroundModeEnabled, isTrue);
  });
}
