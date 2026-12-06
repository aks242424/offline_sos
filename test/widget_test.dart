import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offline_sos/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('OfflineSosApp renders primary navigation tabs', (tester) async {
    await tester.pumpWidget(const OfflineSosApp());
    await tester.pump();

    expect(find.text('Offline SOS Mesh'), findsOneWidget);

    final bottomNav = find.byType(BottomNavigationBar);
    expect(
      find.descendant(of: bottomNav, matching: find.text('SOS')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bottomNav, matching: find.text('Feed')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bottomNav, matching: find.text('Archive')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bottomNav, matching: find.text('Identity')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bottomNav, matching: find.text('Settings')),
      findsOneWidget,
    );
  });
}
