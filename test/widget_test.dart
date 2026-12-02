import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offline_sos/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const notifChannel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notifChannel, (call) async {
          if (call.method == 'initialize') return true;
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notifChannel, null);
  });

  testWidgets('OfflineSosApp renders primary navigation tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const OfflineSosApp());
    await tester.pumpAndSettle();

    expect(find.text('Offline SOS'), findsOneWidget);
    expect(find.byIcon(Icons.sos_rounded), findsWidgets);
    expect(find.byIcon(Icons.chat_bubble_rounded), findsOneWidget);
    expect(find.byIcon(Icons.archive_rounded), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
  });
}
