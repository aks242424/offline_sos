import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offline_sos/core/models/sos_message.dart';
import 'package:offline_sos/core/models/tag_models.dart';
import 'package:offline_sos/core/ui/feed_theme_presets.dart';
import 'package:offline_sos/core/ui/futuristic_widgets.dart';
import 'package:offline_sos/core/ui/mesh_theme.dart';
import 'package:offline_sos/features/emergency/emergency_tab.dart';
import 'package:offline_sos/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('OfflineSosApp renders futuristic Command Hub, tags, dial safeguard, and nav', (
    tester,
  ) async {
    await tester.pumpWidget(const OfflineSosApp());
    await tester.pump();

    final appBar = find.byType(AppBar);
    expect(
      find.descendant(of: appBar, matching: find.byType(Image)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: appBar, matching: find.text('Offline SOS')),
      findsOneWidget,
    );
    expect(find.byTooltip('Reload / Rescan Mesh'), findsOneWidget);
    expect(find.byTooltip('Switch to Light Mode'), findsOneWidget);

    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('No Link'), findsOneWidget);
    expect(find.text('Bluetooth'), findsOneWidget);
    expect(find.text('Off'), findsNWidgets(2));
    expect(find.text('Location'), findsWidgets);

    for (final tagName in [
      'SOS',
      'Medical',
      'Trapped',
      'Supplies',
      'Location',
      'Safe',
    ]) {
      if (find.text(tagName).evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          find.text(tagName),
          200,
          scrollable: find.byType(Scrollable).first,
        );
      }
      expect(find.text(tagName), findsWidgets);
    }

    // Select 'Location' and verify dial button background matches Location green
    await tester.ensureVisible(find.text('Location').last);
    await tester.pump();
    await tester.tap(find.text('Location').last);
    await tester.pump();
    final dialFinder = find.byKey(const ValueKey<String>('sos_action_button'));
    await tester.scrollUntilVisible(
      dialFinder,
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(dialFinder, findsOneWidget);
    final dialMaterial = tester.widget<Material>(
      find.ancestor(of: dialFinder, matching: find.byType(Material)).first,
    );
    expect(dialMaterial.color, const Color(0xFF22C55E));

    // Verify slot swap works for slot 2 ('Trapped' -> 'Hazard')
    final swapIcons = find.byIcon(Icons.swap_horiz_rounded);
    await tester.scrollUntilVisible(
      swapIcons.first,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(swapIcons, findsNWidgets(4));
    await tester.ensureVisible(swapIcons.first);
    await tester.pump();
    await tester.tap(swapIcons.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.scrollUntilVisible(
      find.text('Hazard'),
      140,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Hazard'));
    await tester.pump();
    await tester.tap(find.text('Hazard'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.scrollUntilVisible(
      find.text('Hazard'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Hazard'), findsOneWidget);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, 300));
    await tester.pump();
    await tester.ensureVisible(dialFinder);
    await tester.pump();
    await tester.tap(dialFinder);
    await tester.pump();
    expect(find.text('Cancel Broadcast'), findsOneWidget);
    await tester.tap(find.text('Cancel Broadcast'));
    await tester.pump();
    expect(find.text('Cancel Broadcast'), findsNothing);

    for (final label in ['SOS', 'Feed', 'Archive', 'Identity', 'Settings']) {
      expect(find.byTooltip(label), findsOneWidget);
    }

    await tester.scrollUntilVisible(
      find.text('Live Mesh Topology'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Live Mesh Topology'), findsOneWidget);
  });

  testWidgets(
    'toggles smoothly between Dark and Light mode across all redesigned tabs at 360x640 1.2x',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final receivedMsg = SosMessage(
        messageId: 'msg-1',
        senderNode: 'FieldUnit-2',
        senderRole: 'Peer',
        isDirect: false,
        category: 'SOS',
        routeAsAlert: true,
        text: 'Need water near North Gate [GPS 12.97160, 77.59460]',
        includesLocation: true,
        lat: 12.9716,
        lng: 77.5946,
        hopCount: 1,
        timestamp: DateTime.now().toIso8601String(),
        deliveryStatus: 'Relayed to 1 peer',
      );
      final sentMsg = SosMessage(
        messageId: 'msg-2',
        senderNode: 'OfflineNode',
        senderRole: 'Owner',
        isDirect: false,
        category: 'SOS',
        routeAsAlert: true,
        text: 'Heading to North Gate now',
        includesLocation: false,
        lat: null,
        lng: null,
        hopCount: 0,
        timestamp: DateTime.now().toIso8601String(),
        deliveryStatus: 'Relayed to 1 peer',
      );

      SharedPreferences.setMockInitialValues({
        'offline_sos_text_scale_v20': 1.20,
        'offline_sos_med_blood_group_v1': 'O+',
        'offline_sos_med_allergies_v1': 'Penicillin',
        'offline_sos_med_medications_v1': 'EpiPen',
        'offline_sos_med_phone_v20': '+91 9876543210',
        'offline_sos_med_parent_phone_v20': '+91 9000011111',
        'offline_sos_single_guardian_name_v20': 'Alex',
        'offline_sos_single_guardian_rel_v1': 'Sibling',
        'offline_sos_messages_v20': [
          jsonEncode(sentMsg.toJson()),
          jsonEncode(receivedMsg.toJson()),
        ],
      });

      await tester.pumpWidget(const OfflineSosApp());
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      // Saved active alerts must not trigger a phantom red dot on Feed
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('nav_tab_feed')),
          matching: find.byType(Positioned),
        ),
        findsNothing,
      );

      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.dark,
      );
      expect(
        OfflineSosTheme.colorsOf(tester.element(find.byType(Scaffold))).scaffold,
        OfflineSosColors.dark.scaffold,
      );

      await tester.tap(find.byTooltip('Switch to Light Mode'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final midScaffoldBg = OfflineSosTheme.colorsOf(
        tester.element(find.byType(Scaffold)),
      ).scaffold;
      expect(midScaffoldBg, isNot(equals(OfflineSosColors.dark.scaffold)));
      expect(midScaffoldBg, isNot(equals(OfflineSosColors.light.scaffold)));

      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.light,
      );
      expect(
        OfflineSosTheme.colorsOf(tester.element(find.byType(Scaffold))).scaffold,
        OfflineSosColors.light.scaffold,
      );

      // Feed Tab
      await tester.tap(find.byKey(const ValueKey<String>('nav_tab_feed')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('FieldUnit-2'), findsOneWidget);
      // Inline [GPS ...] text is stripped from chat body and shown in footer bar
      expect(find.text('Need water near North Gate'), findsOneWidget);
      expect(find.textContaining('[GPS'), findsNothing);
      expect(find.text('12.9716, 77.5946'), findsOneWidget);
      await tester.tap(find.text('FieldUnit-2'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      expect(find.text('Reply'), findsOneWidget);
      Navigator.of(tester.element(find.text('Reply'))).pop();
      await tester.pump(const Duration(milliseconds: 350));

      // Archive / Storage Tab
      await tester.tap(find.byKey(const ValueKey<String>('nav_tab_archive')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('Archive Vault'), findsOneWidget);
      expect(find.text('Stored'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('archive_filter_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Filter Archive'), findsOneWidget);
      expect(find.text('All Items'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Identity & Medical Tab
      await tester.tap(find.byKey(const ValueKey<String>('nav_tab_identity')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Emergency Medical ID'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Emergency Medical ID'), findsOneWidget);
      expect(find.text('O+'), findsWidgets);
      expect(find.text('EpiPen'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Show full details'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Show full details'));
      await tester.pump();
      await tester.tap(find.text('Show full details'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: 'after Show full details');
      expect(find.text('Hide full details'), findsOneWidget);
      expect(find.text('Phone Number'), findsOneWidget);
      expect(find.text('+91 9876543210'), findsOneWidget);
      expect(find.text('Emergency Phone'), findsOneWidget);
      expect(find.text('+91 9000011111'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Sibling'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull, reason: 'after scroll to Sibling');
      expect(find.text('Sibling'), findsOneWidget);

      // Settings Preferences List + Search + Mesh Diagnostics Screen
      await tester.tap(find.byKey(const ValueKey<String>('nav_tab_settings')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('Preferences'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Run in Background'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Mesh Diagnostics'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Mesh Diagnostics'));
      await tester.pump();
      await tester.tap(find.text('Mesh Diagnostics'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      expect(find.text('Live Mesh Topology'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('diagnostics_recent_events_toggle')),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('MESSAGE COUNTS'), findsOneWidget);
      expect(find.text('Recent Events'), findsOneWidget);
      expect(find.text('No recent events.'), findsNothing);
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('diagnostics_recent_events_toggle')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('diagnostics_recent_events_toggle')),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.ensureVisible(find.text('No recent events.'));
      await tester.pump();
      expect(find.text('No recent events.'), findsOneWidget);
      Navigator.of(tester.element(find.text('Live Mesh Topology'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Back to SOS Hub and switch to Dark Mode
      await tester.tap(find.byKey(const ValueKey<String>('nav_tab_sos')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Switch to Dark Mode'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.dark,
      );
    },
  );

  testWidgets('PIN prompts every time for protected actions while showing basic Name, Phone & Address', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'offline_sos_4digit_pin_v20': '1234',
      'offline_sos_med_name_v20': 'Rohan Sharma',
      'offline_sos_med_phone_v20': '+91 9811122233',
      'offline_sos_med_address_v20': 'Sector 14, Delhi',
      'offline_sos_med_blood_group_v1': 'AB-',
      'offline_sos_med_medications_v1': 'Insulin',
    });

    await tester.pumpWidget(const OfflineSosApp());
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byKey(const ValueKey<String>('nav_tab_identity')));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('PIN Active'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('identity_avatar_button')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('identity_avatar_button')));
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('Rohan Sharma'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rohan Sharma'), findsOneWidget);
    expect(find.text('+91 9811122233'), findsOneWidget);
    expect(find.text('Sector 14, Delhi'), findsOneWidget);
    expect(find.text('AB-'), findsNothing);
    expect(find.text('Insulin'), findsNothing);

    await tester.ensureVisible(find.text('View (PIN)').first);
    await tester.pump();
    await tester.tap(find.text('View (PIN)').first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Enter 4-Digit PIN'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '1234');
    await tester.tap(find.text('Confirm'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.scrollUntilVisible(
      find.text('AB-'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('AB-'), findsOneWidget);
    expect(find.text('Insulin'), findsOneWidget);

    // Protected actions like Change PIN must prompt for PIN again every time
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 400));
    await tester.pump();
    await tester.ensureVisible(find.text('Manage PIN'));
    await tester.pump();
    await tester.tap(find.text('Manage PIN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Change PIN'), findsOneWidget);
    expect(find.text('Forgot PIN'), findsOneWidget);
    expect(find.text('Remove PIN'), findsOneWidget);
    await tester.ensureVisible(find.text('Change PIN'));
    await tester.pump();
    await tester.tap(find.text('Change PIN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Enter 4-Digit PIN'), findsOneWidget);
  });

  testWidgets('Feed deterministic sender colors, Direct Chat target picker, and Preferences search render cleanly', (
    tester,
  ) async {
    expect(
      MeshSenderColorCatalog.selfStyle.accent,
      isNot(equals(MeshSenderColorCatalog.forSender('DeviceA').accent)),
    );
    expect(
      MeshSenderColorCatalog.forSender('DeviceA').accent,
      isNot(equals(MeshSenderColorCatalog.forSender('DeviceB').accent)),
    );

    await tester.pumpWidget(const OfflineSosApp());
    await tester.pump(const Duration(milliseconds: 300));

    // Open Feed -> Chat sub-tab -> Direct Chat UI (only in Chat, hidden in Alerts)
    await tester.tap(find.byKey(const ValueKey<String>('nav_tab_feed')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Alerts (0)'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('All Mesh'), findsNothing);
    expect(find.byKey(const ValueKey<String>('direct_chat_target_button')), findsNothing);

    await tester.tap(find.text('Chat (0)'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('All Mesh'), findsOneWidget);
    expect(find.text('Broadcast · All Mesh'), findsOneWidget);
    expect(find.text('GPS'), findsOneWidget);
    expect(find.text('Send'), findsOneWidget);
    await tester.tap(find.text('GPS'));
    await tester.pump();
    expect(find.text('GPS On'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('direct_chat_target_button')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Select Chat Target'), findsOneWidget);
    expect(find.text('All Mesh Peers'), findsOneWidget);
    expect(find.text('CONNECTED DEVICES'), findsOneWidget);
    Navigator.of(tester.element(find.text('Select Chat Target'))).pop();
    await tester.pump(const Duration(milliseconds: 350));

    // Open Settings -> Tags & Preset Messages (fixed built-in routing + 3 preset options + PIN-gated custom routing)
    await tester.tap(find.byKey(const ValueKey<String>('nav_tab_settings')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Tags & Preset Messages'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('SOS'), findsOneWidget);
    await tester.ensureVisible(find.text('SOS'));
    await tester.pump();
    await tester.tap(find.text('SOS'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('QUICK PRESET MESSAGES'), findsOneWidget);
    expect(
      find.text('Critical danger here — send rescue immediately!'),
      findsOneWidget,
    );
    expect(find.text('Important tag · always sent as an Alert.'), findsOneWidget);
    expect(find.text('Route to Alerts'), findsNothing);
    await tester.ensureVisible(find.text('Cancel'));
    await tester.pump();
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Custom tags default to Chat and require PIN to switch Alert routing
    await tester.tap(find.text('Tags & Preset Messages'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.ensureVisible(find.text('Add Tag'));
    await tester.pump();
    await tester.tap(find.text('Add Tag'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('New Custom Tag'), findsOneWidget);
    expect(find.text('Send as Emergency Alert (PIN)'), findsOneWidget);
    await tester.ensureVisible(find.text('Send as Emergency Alert (PIN)'));
    await tester.pump();
    await tester.tap(find.text('Send as Emergency Alert (PIN)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('PIN Required'), findsOneWidget);
    await tester.tap(find.text('Cancel').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.text('Cancel'));
    await tester.pump();
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Open Settings -> Search Preferences
    await tester.tap(find.byTooltip('Search Preferences'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, 'Battery');
    await tester.pump();
    expect(find.text('Battery Optimization'), findsOneWidget);
    expect(find.text('Appearance'), findsNothing);

    // Open Identity -> Set PIN sheet
    await tester.tap(find.byKey(const ValueKey<String>('nav_tab_identity')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Set PIN'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Set Security PIN'), findsOneWidget);
    expect(find.text('Save PIN'), findsOneWidget);
  });

  test('OfflineSosColors.lerp interpolates custom theme tokens', () {
    final mid = OfflineSosColors.dark.lerp(OfflineSosColors.light, 0.5);
    expect(
      mid.scaffold,
      Color.lerp(
        OfflineSosColors.dark.scaffold,
        OfflineSosColors.light.scaffold,
        0.5,
      ),
    );
    expect(
      mid.surfaceSecondary,
      Color.lerp(
        OfflineSosColors.dark.surfaceSecondary,
        OfflineSosColors.light.surfaceSecondary,
        0.5,
      ),
    );
    expect(
      mid.surfaceElevated,
      Color.lerp(
        OfflineSosColors.dark.surfaceElevated,
        OfflineSosColors.light.surfaceElevated,
        0.5,
      ),
    );
    expect(mid.tagDarkenFactor, closeTo(0.11, 0.0001));
    expect(OfflineSosColors.dark.border.a, 1.0);
    expect(OfflineSosColors.light.border.a, 1.0);
    expect(
      OfflineSosColors.dark.solidTint(OfflineSosColors.dark.accent).a,
      1.0,
    );
    expect(
      OfflineSosColors.light.solidTint(OfflineSosColors.light.info).a,
      1.0,
    );
  });

  testWidgets('MeshTopologyCanvas renders multiple connected peers without errors', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: OfflineSosTheme.dark,
        home: const Scaffold(
          body: Center(
            child: MeshTopologyCanvas(
              localNodeName: 'CPH2249',
              meshActive: true,
              connectedPeerNames: ['SM-A042F', 'FieldUnit-2', 'Rescue-3'],
              discoveredCount: 3,
              height: 200,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.byType(MeshTopologyCanvas), findsOneWidget);
  });

  testWidgets('EmergencyTabView status tiles use distinct per-option and per-mode colors', (
    tester,
  ) async {
    const sosTag = MeshTagItem(
      name: 'SOS',
      subtitle: 'Alert',
      defaultValue: 'Need immediate help!',
      icon: Icons.warning_amber_rounded,
      color: Color(0xFFFF512F),
      sendAsAlert: true,
    );

    Color? tileFill(String keyName) {
      final finder = find.byKey(ValueKey<String>(keyName));
      final material = tester.widget<Material>(
        find.descendant(of: finder, matching: find.byType(Material)).first,
      );
      return material.color;
    }

    Future<void> pumpMode({
      required bool meshActive,
      required Map<String, String> peers,
      required bool bt,
      required bool loc,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: OfflineSosTheme.dark,
          home: Scaffold(
            body: EmergencyTabView(
              scale: 1.0,
              bottomInset: 0,
              activeTag: sosTag,
              tiles: const [sosTag],
              selectedTagName: 'SOS',
              connectedPeers: peers,
              meshActive: meshActive,
              sending: false,
              bluetoothAllowed: bt,
              locationAllowed: loc,
              onSelectTag: (_) {},
              onOpenSlotPicker: (_) {},
              onSend: () {},
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await pumpMode(
      meshActive: true,
      peers: const {'p1': 'SM-A042F'},
      bt: true,
      loc: true,
    );
    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('1 Peer'), findsOneWidget);
    expect(find.text('On'), findsNWidgets(2));
    final meshConnected = tileFill('status_tile_mesh');
    final btOn = tileFill('status_tile_bluetooth');
    final locOn = tileFill('status_tile_location');
    expect({meshConnected, btOn, locOn}.length, 3);

    await pumpMode(
      meshActive: true,
      peers: const {},
      bt: false,
      loc: false,
    );
    expect(find.text('Scanning'), findsOneWidget);
    expect(find.text('0 Peers'), findsOneWidget);
    expect(find.text('Off'), findsNWidgets(2));
    final meshScanning = tileFill('status_tile_mesh');
    final btOff = tileFill('status_tile_bluetooth');
    final locOff = tileFill('status_tile_location');
    expect({meshScanning, btOff, locOff}.length, 3);
    expect(meshScanning, isNot(meshConnected));
    expect(btOff, isNot(btOn));
    expect(locOff, isNot(locOn));

    await pumpMode(
      meshActive: false,
      peers: const {},
      bt: false,
      loc: false,
    );
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('No Link'), findsOneWidget);
    final meshOffline = tileFill('status_tile_mesh');
    expect(meshOffline, isNot(meshConnected));
    expect(meshOffline, isNot(meshScanning));
  });
}
