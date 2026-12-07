import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offline_sos/core/models/sos_message.dart';
import 'package:offline_sos/core/models/tag_models.dart';
import 'package:offline_sos/core/ui/feed_theme_presets.dart';
import 'package:offline_sos/core/ui/futuristic_widgets.dart';
import 'package:offline_sos/core/ui/mesh_theme.dart';
import 'package:offline_sos/core/storage/diagnostic_event_repository.dart';
import 'package:offline_sos/core/utils/display_formatters.dart';
import 'package:offline_sos/features/diagnostics/mesh_diagnostics_screen.dart';
import 'package:offline_sos/features/emergency/emergency_tab.dart';
import 'package:offline_sos/features/messages/message_entry_card.dart';
import 'package:offline_sos/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('storage sizes use readable units at each threshold', () {
    expect(formatStorageSize(0), '0 B');
    expect(formatStorageSize(1023), '1023 B');
    expect(formatStorageSize(1024), '1.0 KB');
    expect(formatStorageSize(1024 * 1024), '1.0 MB');
    expect(formatStorageSize(1024 * 1024 * 1024), '1.0 GB');
    expect(formatStorageSize(1024 * 1024 * 1024 * 1024), '1.0 TB');
  });

  testWidgets('Clear all updates Recent Events only after authorization', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var authorized = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: OfflineSosTheme.dark,
        home: MeshDiagnosticsScreen(
          localNodeName: 'Local',
          fallbackNodeId: 'NODE',
          deviceModel: 'Test device',
          meshActive: false,
          diagnosticHint: null,
          connectedPeers: const {},
          discoveredCount: 0,
          allMessages: const [],
          duplicatesDropped: 0,
          storageBytes: 0,
          backgroundModeEnabled: false,
          bluetoothOn: false,
          locationOn: false,
          hasLocationFix: false,
          diagnosticEvents: const ['[12/07 12:00:00] Mesh started'],
          onRestartMesh: () async {},
          onClearEvents: () async => authorized ? <String>[] : null,
        ),
      ),
    );

    final clearButton = find.byKey(
      const ValueKey<String>('diagnostics_clear_all_events'),
    );
    await tester.ensureVisible(clearButton);
    await tester.tap(clearButton);
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('diagnostics_event_count')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );

    authorized = true;
    await tester.tap(clearButton);
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('diagnostics_event_count')),
        matching: find.text('0'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('clearing diagnostic events without a PIN asks only to confirm', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final seedEvent = DiagnosticEvent(
      occurredAt: DateTime.now(),
      message: 'Persisted diagnostic event',
    );
    SharedPreferences.setMockInitialValues({
      PrefsDiagnosticEventRepository.storageKey: jsonEncode([
        seedEvent.toJson(),
      ]),
    });

    await tester.pumpWidget(const OfflineSosApp());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey<String>('nav_tab_settings')));
    await tester.pump(const Duration(milliseconds: 300));
    if (find.text('Got it').evaluate().isNotEmpty) {
      await tester.tap(find.text('Got it'));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.scrollUntilVisible(
      find.text('Mesh Diagnostics'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Mesh Diagnostics'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('diagnostics_clear_all_events')),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('diagnostics_clear_all_events')),
    );
    await tester.pump();

    expect(find.text('PIN Required'), findsNothing);
    expect(find.text('Enter 4-Digit PIN'), findsNothing);
    expect(find.text('Clear all recent events?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Clear all'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final persistedEvents = await PrefsDiagnosticEventRepository()
        .loadRecentEvents();
    expect(
      persistedEvents.any((event) => event.message == seedEvent.message),
      isFalse,
    );
  });

  testWidgets('clearing diagnostic events asks for a configured PIN', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final seedEvent = DiagnosticEvent(
      occurredAt: DateTime.now(),
      message: 'Persisted diagnostic event',
    );
    SharedPreferences.setMockInitialValues({
      'offline_sos_4digit_pin_v20': '1234',
      PrefsDiagnosticEventRepository.storageKey: jsonEncode([
        seedEvent.toJson(),
      ]),
    });

    await tester.pumpWidget(const OfflineSosApp());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey<String>('nav_tab_settings')));
    await tester.pump(const Duration(milliseconds: 300));
    if (find.text('Got it').evaluate().isNotEmpty) {
      await tester.tap(find.text('Got it'));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.scrollUntilVisible(
      find.text('Mesh Diagnostics'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Mesh Diagnostics'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('diagnostics_clear_all_events')),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('diagnostics_clear_all_events')),
    );
    await tester.pump();

    expect(find.text('Enter 4-Digit PIN'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '1234');
    await tester.tap(find.text('Confirm'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Clear all recent events?'), findsOneWidget);
    final persistedEvents = await PrefsDiagnosticEventRepository()
        .loadRecentEvents();
    expect(
      persistedEvents.any((event) => event.message == seedEvent.message),
      isTrue,
    );
  });

  testWidgets('Storage & Activity removes quota and clears Recent Events', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final seedEvent = DiagnosticEvent(
      occurredAt: DateTime.now(),
      message: 'Persisted diagnostic event',
    );
    SharedPreferences.setMockInitialValues({
      PrefsDiagnosticEventRepository.storageKey: jsonEncode([
        seedEvent.toJson(),
      ]),
    });

    await tester.pumpWidget(const OfflineSosApp());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey<String>('nav_tab_settings')));
    await tester.pump(const Duration(milliseconds: 300));
    if (find.text('Got it').evaluate().isNotEmpty) {
      await tester.tap(find.text('Got it'));
      await tester.pump(const Duration(milliseconds: 300));
    }

    final storageRow = find.text('Storage & Activity').last;
    await tester.ensureVisible(storageRow);
    await tester.tap(storageRow);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('512 KB'), findsNothing);
    expect(find.textContaining('quota'), findsNothing);
    await tester.tap(find.text('Recent Events'));
    await tester.pump();
    final clearButton = find.byKey(
      const ValueKey<String>('settings_clear_all_events'),
    );
    expect(clearButton, findsOneWidget);
    await tester.tap(clearButton);
    await tester.pump();
    expect(find.text('Clear all recent events?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Clear all'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('No recent events.'), findsOneWidget);
  });

  testWidgets(
    'OfflineSosApp renders futuristic Command Hub, tags, dial safeguard, and nav',
    (tester) async {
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
      final dialFinder = find.byKey(
        const ValueKey<String>('sos_action_button'),
      );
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
    },
  );

  testWidgets('uses tablet navigation and fits each main tab', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const OfflineSosApp());
    await tester.pump();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (final tab in ['sos', 'feed', 'archive', 'identity', 'settings']) {
      await tester.tap(find.byKey(ValueKey<String>('nav_tab_$tab')));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Tab: $tab');
    }

    if (find.text('Got it').evaluate().isNotEmpty) {
      await tester.tap(find.text('Got it'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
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
      final archivedMsg = SosMessage(
        messageId: 'msg-arch-1',
        senderNode: 'Relay-3',
        senderRole: 'Peer',
        isDirect: false,
        category: 'Safe',
        routeAsAlert: false,
        text: 'Camp perimeter secure',
        includesLocation: false,
        lat: null,
        lng: null,
        hopCount: 1,
        timestamp: DateTime.now().toIso8601String(),
        deliveryStatus: 'Received',
        isArchived: true,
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
          jsonEncode(archivedMsg.toJson()),
        ],
      });

      await tester.pumpWidget(const OfflineSosApp());
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      final sosGrid = tester.widget<GridView>(find.byType(GridView).first);
      expect(
        sosGrid.gridDelegate,
        isA<SliverGridDelegateWithFixedCrossAxisCount>().having(
          (delegate) => delegate.crossAxisCount,
          'crossAxisCount',
          3,
        ),
      );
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
        OfflineSosTheme.colorsOf(tester.element(find.byType(Scaffold)))
            .scaffold,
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
        OfflineSosTheme.colorsOf(tester.element(find.byType(Scaffold)))
            .scaffold,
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
      // Verify Line 1 (Status + Tags) stays on 1 row above Line 2 (Date·Time + GPS)
      final fieldCardFinder = find.ancestor(
        of: find.text('FieldUnit-2'),
        matching: find.byType(MessageEntryCard),
      );
      final gpsCenter = tester.getCenter(
        find.descendant(
          of: fieldCardFinder,
          matching: find.text('12.9716, 77.5946'),
        ),
      );
      final timeCenter = tester.getCenter(
        find.descendant(
          of: fieldCardFinder,
          matching: find.textContaining(
            RegExp(r'\d{2} \w{3} \d{2} · \d{1,2}:\d{2}'),
          ),
        ),
      );
      final statusCenter = tester.getCenter(
        find.descendant(
          of: fieldCardFinder,
          matching: find.text('Relayed to 1 peer'),
        ),
      );
      final tagCenter = tester.getCenter(
        find.descendant(of: fieldCardFinder, matching: find.text('SOS')),
      );
      expect((statusCenter.dy - tagCenter.dy).abs(), lessThan(4.0));
      expect((timeCenter.dy - gpsCenter.dy).abs(), lessThan(4.0));
      expect(gpsCenter.dy, greaterThan(statusCenter.dy));
      await tester.tap(find.text('FieldUnit-2'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      expect(find.text('Reply'), findsOneWidget);
      Navigator.of(tester.element(find.text('Reply'))).pop();
      await tester.pump(const Duration(milliseconds: 350));

      // Archive Vault details, retention, and bulk actions
      await tester.tap(find.byKey(const ValueKey<String>('nav_tab_archive')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('Archive Vault'), findsOneWidget);
      expect(find.text('Total messages'), findsOneWidget);
      expect(find.text('512 KB'), findsNothing);
      expect(
        tester
            .getSize(find.byKey(const ValueKey<String>('archive_vault_card')))
            .height,
        lessThan(360),
      );
      expect(
        find.byKey(const ValueKey<String>('archive_vault_select_all')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('archive_vault_delete_all')),
        findsOneWidget,
      );
      final restoreButton = tester.widget<TextButton>(
        find.byKey(const ValueKey<String>('archive_vault_restore_selected')),
      );
      expect(restoreButton.onPressed, isNull);
      expect(find.text('Select All'), findsOneWidget);
      expect(find.text('Delete All'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('archive_vault_select_all')),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.textContaining('Restore ('), findsOneWidget);
      expect(find.textContaining('Delete ('), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('archive_vault_delete_selected')),
        findsOneWidget,
      );
      expect(find.text('Selected'), findsNothing);
      await tester.tap(
        find.byKey(const ValueKey<String>('archive_vault_select_all')),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        find.byKey(const ValueKey<String>('archive_vault_delete_all')),
        findsOneWidget,
      );
      final totalMessagesRow = find.byKey(
        const ValueKey<String>('archive_vault_total_messages'),
      );
      final totalMessagesValue = find
          .descendant(of: totalMessagesRow, matching: find.byType(Text))
          .last;
      expect(
        tester.getRect(totalMessagesValue).right,
        greaterThan(tester.getRect(totalMessagesRow).right - 60),
      );
      await tester.tap(totalMessagesRow);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Total messages'), findsWidgets);
      expect(find.text('Categories'), findsNothing);
      expect(find.text('Tags'), findsNothing);
      final breakdownSheet = find.byKey(
        const ValueKey<String>('archive_vault_breakdown_sheet'),
      );
      expect(
        find.descendant(of: breakdownSheet, matching: find.text('SOS')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: breakdownSheet, matching: find.text('Safe')),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close').last);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(
        find.byKey(const ValueKey<String>('archive_vault_archived_count')),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Archived messages'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(
            const ValueKey<String>('archive_vault_breakdown_sheet'),
          ),
          matching: find.text('Safe'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close').last);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(
        find.byKey(const ValueKey<String>('archive_vault_storage_used')),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.descendant(
          of: find.byKey(
            const ValueKey<String>('archive_vault_breakdown_sheet'),
          ),
          matching: find.text('Space used'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('proportionally attributed'), findsNothing);
      expect(find.textContaining('counted once'), findsNothing);
      expect(find.text('Categories'), findsNothing);
      expect(find.text('Tags'), findsNothing);
      await tester.tap(find.byTooltip('Close').last);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(
        find.byKey(const ValueKey<String>('archive_vault_retention')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Never'), findsOneWidget);
      expect(find.text('5 days'), findsNothing);
      Navigator.of(tester.element(find.text('Never'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(
        find.byKey(const ValueKey<String>('archive_filter_button')),
      );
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
      final medicalTitleRect = tester.getRect(
        find.text('Emergency Medical ID'),
      );
      final bloodGroupBadgeRect = tester.getRect(
        find.byKey(
          const ValueKey<String>('identity_medical_blood_group_badge'),
        ),
      );
      final medicalEditRect = tester.getRect(
        find.byKey(const ValueKey<String>('identity_medical_edit')),
      );
      expect(bloodGroupBadgeRect.top, greaterThan(medicalTitleRect.bottom));
      expect(medicalEditRect.top, lessThan(bloodGroupBadgeRect.top));
      expect(
        find.byKey(const ValueKey<String>('identity_medical_edit')),
        findsOneWidget,
      );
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
      expect(find.text('Your privacy and background settings'), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('Preferences'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Run in Background'), findsOneWidget);
      expect(
        find.text('Off by default; enable to keep mesh active in background'),
        findsNothing,
      );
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

  testWidgets(
    'PIN protects clinical ID, allows viewing Guardian without PIN, and locks after 5 wrong attempts',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'offline_sos_4digit_pin_v20': '1234',
        'offline_sos_med_name_v20': 'Rohan Sharma',
        'offline_sos_med_phone_v20': '+91 9811122233',
        'offline_sos_med_address_v20': 'Sector 14, Delhi',
        'offline_sos_med_blood_group_v1': 'AB-',
        'offline_sos_med_medications_v1': 'Insulin',
        'offline_sos_single_guardian_name_v20': 'Priya Sharma',
        'offline_sos_single_guardian_phone_v20': '+91 9822233344',
        'offline_sos_single_guardian_rel_v1': 'Mother',
      });

      await tester.pumpWidget(const OfflineSosApp());
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const ValueKey<String>('nav_tab_identity')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('PIN Active'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('identity_avatar_button')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('identity_avatar_button')),
      );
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

      // Guardian Contact details are visible immediately without entering PIN
      await tester.scrollUntilVisible(
        find.text('Priya Sharma'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Priya Sharma'), findsOneWidget);
      expect(find.text('+91 9822233344'), findsOneWidget);
      expect(find.text('Mother'), findsOneWidget);

      // Editing Guardian still requires PIN
      await tester.tap(
        find.byKey(const ValueKey<String>('identity_guardian_edit')),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Enter 4-Digit PIN'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 250));

      // Unlock clinical medical ID with correct PIN
      await tester.scrollUntilVisible(
        find.text('View (PIN)'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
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

      // Protected actions like Manage PIN -> Wrong PIN Lockout option & 5-try lockout
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 500));
      await tester.pump();
      await tester.ensureVisible(find.text('Manage PIN'));
      await tester.pump();
      await tester.tap(find.text('Manage PIN'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Change PIN'), findsOneWidget);
      expect(find.text('Wrong PIN Lockout'), findsOneWidget);
      expect(find.text('Forgot PIN'), findsOneWidget);
      expect(find.text('Remove PIN'), findsOneWidget);
      await tester.ensureVisible(find.text('Change PIN'));
      await tester.pump();
      await tester.tap(find.text('Change PIN'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Enter 4-Digit PIN'), findsOneWidget);

      // 5 wrong PIN attempts trigger PIN Locked screen
      for (int attempt = 1; attempt <= 4; attempt++) {
        await tester.enterText(find.byType(TextField).last, '9999');
        await tester.tap(find.text('Confirm'));
        await tester.pump();
        expect(find.textContaining('${5 - attempt} attempt'), findsOneWidget);
      }
      await tester.enterText(find.byType(TextField).last, '9999');
      await tester.tap(find.text('Confirm'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('PIN Locked'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pump(const Duration(milliseconds: 250));
    },
  );

  testWidgets(
    'Feed deterministic sender colors, Direct Chat target picker, and Preferences search render cleanly',
    (tester) async {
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
      expect(
        find.byKey(const ValueKey<String>('direct_chat_target_button')),
        findsNothing,
      );

      await tester.tap(find.text('Chat (0)'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Broadcast'), findsOneWidget);
      expect(find.text('All Mesh'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('direct_chat_tags_button')),
        findsOneWidget,
      );
      expect(find.text('GPS'), findsOneWidget);
      expect(find.text('Enter message…'), findsOneWidget);
      await tester.tap(find.text('GPS'));
      await tester.pump();
      expect(find.text('GPS On'), findsOneWidget);
      await tester.tap(find.text('GPS On'));
      await tester.pump();
      expect(find.text('GPS'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('direct_chat_target_button')),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Select Chat Target'), findsOneWidget);
      expect(find.text('All Mesh Peers'), findsOneWidget);
      expect(find.text('Broadcast to all connected devices'), findsNothing);
      expect(find.text('CONNECTED DEVICES (0)'), findsOneWidget);
      Navigator.of(tester.element(find.text('Select Chat Target'))).pop();
      await tester.pump(const Duration(milliseconds: 350));

      // Open Row 2 Tags picker directly -> verify BUILT-IN TAGS & CUSTOM TAGS lists
      await tester.tap(
        find.byKey(const ValueKey<String>('direct_chat_tags_button')),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Chat Tags'), findsOneWidget);
      expect(find.text('BUILT-IN TAGS'), findsOneWidget);
      expect(find.text('CUSTOM TAGS'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 300));

      // Open Compose Dialog -> choose multiple visual tags ('SOS' & 'Help') -> verify stays in Chat (visual only)
      await tester.tap(
        find.byKey(const ValueKey<String>('direct_chat_compose_trigger')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Tags · Chat'), findsNWidgets(2));
      expect(find.text('SEND'), findsOneWidget);
      await tester.tap(find.text('Tags · Chat').last);
      await tester.pump();
      expect(
        find.text('Select multiple tags · Display only (stays in Chat)'),
        findsOneWidget,
      );
      expect(find.text('BUILT-IN TAGS'), findsOneWidget);
      expect(find.text('CUSTOM TAGS'), findsOneWidget);
      await tester.tap(find.text('SOS').last);
      await tester.pump();
      expect(find.text('Tags · Chat +1'), findsNWidgets(2));
      await tester.tap(find.text('Help').last);
      await tester.pump();
      expect(find.text('Tags · Chat +2'), findsNWidgets(2));
      await tester.tap(find.text('Chat').last);
      await tester.pump();
      expect(find.text('Tags · SOS +1'), findsNWidgets(2));
      await tester.enterText(find.byType(TextField).last, 'Camp check-in ok');
      await tester.pump();
      await tester.tap(find.text('SEND'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Alerts (0)'), findsOneWidget);
      expect(find.text('Chat (1)'), findsOneWidget);
      expect(find.text('Camp check-in ok'), findsOneWidget);
      expect(find.text('SOS'), findsWidgets);
      expect(find.text('Help'), findsOneWidget);
      expect(find.text('No GPS'), findsOneWidget);

      // Open Settings -> Button-list Text Size (50%..200%) & Date/Time/Location picker
      await tester.tap(find.byKey(const ValueKey<String>('nav_tab_settings')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      if (find
          .text('Your privacy and background settings')
          .evaluate()
          .isNotEmpty) {
        await tester.tap(find.text('Got it'));
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.text('Mesh Configuration'), findsNothing);
      expect(find.text('Privacy & About'), findsNothing);
      expect(find.text('Text Size'), findsOneWidget);
      await tester.tap(find.text('Text Size'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Select Text Size'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('200%'), findsOneWidget);
      await tester.tap(find.text('150%'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('150%'), findsOneWidget);
      await tester.tap(find.text('Text Size'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('100%').last);
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Date, Time & Location'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('LIVE MESSAGE PREVIEW'), findsOneWidget);
      expect(find.text('Date Format'), findsOneWidget);
      expect(find.text('Time Format'), findsOneWidget);
      expect(find.text('Location Format'), findsOneWidget);
      expect(find.text('2026-12-07'), findsNothing);
      await tester.tap(find.text('Time Format'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Select Time Format'), findsOneWidget);
      await tester.tap(find.text('13:30 (24h)'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('07 Dec 26 · 13:30'), findsWidgets);
      await tester.tap(find.text('Time Format'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('1:30 PM (12h)'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.ensureVisible(find.text('Done'));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Check normal-user Permissions dialog (Location, Bluetooth, Nearby Wi-Fi, Notifications)
      await tester.scrollUntilVisible(
        find.text('Permissions'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Permissions'));
      await tester.pump();
      await tester.tap(find.text('Permissions'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('App Permissions'), findsOneWidget);
      expect(find.text('Location'), findsOneWidget);
      expect(find.text('Bluetooth'), findsOneWidget);
      expect(find.text('Bluetooth Advertise'), findsNothing);
      expect(find.text('Battery Exemption'), findsNothing);
      final permissionIconColors = [
        Icons.location_on_rounded,
        Icons.bluetooth_connected_rounded,
        Icons.wifi_rounded,
        Icons.notifications_active_rounded,
      ].map((icon) => tester.widget<Icon>(find.byIcon(icon)).color).toSet();
      expect(permissionIconColors.length, 4);
      Navigator.of(tester.element(find.text('App Permissions'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Open Settings -> Tags & Preset Messages (fixed built-in routing + 3 preset options + PIN-gated custom routing)
      await tester.scrollUntilVisible(
        find.text('Tags & Preset Messages'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Tags & Preset Messages'));
      await tester.pump();
      await tester.tap(find.text('Tags & Preset Messages'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('SOS'), findsWidgets);
      await tester.ensureVisible(find.text('SOS').last);
      await tester.pump();
      await tester.tap(find.text('SOS').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('QUICK PRESET MESSAGES'), findsOneWidget);
      expect(
        find.text('Critical danger here — send rescue immediately!'),
        findsOneWidget,
      );
      expect(
        find.text('Important tag · always sent as an Alert.'),
        findsOneWidget,
      );
      expect(find.text('Route to Alerts'), findsNothing);
      await tester.ensureVisible(find.text('Cancel'));
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Custom tags can switch Alert routing without configuring a PIN.
      await tester.tap(find.text('Tags & Preset Messages'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.ensureVisible(find.text('Add Tag'));
      await tester.pump();
      await tester.tap(find.text('Add Tag'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('New Custom Tag'), findsOneWidget);
      expect(find.text('Send as Emergency Alert'), findsOneWidget);
      await tester.ensureVisible(find.text('Send as Emergency Alert'));
      await tester.pump();
      await tester.tap(find.text('Send as Emergency Alert'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('PIN Required'), findsNothing);
      await tester.ensureVisible(find.text('Cancel'));
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Open Settings -> Search Preferences
      await tester.scrollUntilVisible(
        find.byTooltip('Search Preferences'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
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
    },
  );

  test('MeshDisplayFormats formats dates, AM/PM vs 24h time, and GPS presets independently', () {
    final dt = DateTime(2026, 12, 7, 13, 30);
    const defaults = MeshDisplayFormats();
    expect(defaults.formatDate(dt), '07 Dec 26');
    expect(defaults.formatTime(dt), '1:30 PM');
    expect(defaults.formatDateTime(dt), '07 Dec 26 · 1:30 PM');
    expect(defaults.formatCoords(26.74123, 83.37981), '26.7412, 83.3798');

    const altFormats = MeshDisplayFormats(
      dateFormat: MeshDateFormat.isoYyyyMmDd,
      timeFormat: MeshTimeFormat.h24,
      locationFormat: MeshLocationFormat.compass,
    );
    expect(altFormats.formatDateTime(dt), '2026-12-07 · 13:30');
    expect(
      altFormats.formatCoords(26.74123, -83.37981),
      '26.7412° N, 83.3798° W',
    );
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

  testWidgets(
    'MeshTopologyCanvas renders multiple connected peers without errors',
    (tester) async {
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
    },
  );

  testWidgets('MeshTopologyCanvas renders two connected peers without errors', (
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
              connectedPeerNames: ['SM-A042F', 'A0599P'],
              discoveredCount: 2,
              height: 164,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.byType(MeshTopologyCanvas), findsOneWidget);
  });

  testWidgets('MeshTopologyCanvas handles a large peer list without errors', (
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
              connectedPeerNames: [
                'SM-A042F',
                'A0599P',
                'FieldUnit-2',
                'Rescue-3',
                'Responder-4',
                'Responder-5',
                'Responder-6',
                'Responder-7',
              ],
              discoveredCount: 8,
              height: 164,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.byType(MeshTopologyCanvas), findsOneWidget);
  });

  testWidgets(
    'EmergencyTabView status tiles use distinct per-option and per-mode colors',
    (tester) async {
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

      var meshDiagnosticsOpened = 0;
      var bluetoothSettingsOpened = 0;
      var locationSettingsOpened = 0;

      Future<void> pumpMode({
        required bool meshActive,
        required Map<String, String> peers,
        required bool bt,
        required bool loc,
        VoidCallback? onOpenDiagnostics,
        VoidCallback? onOpenBluetoothSettings,
        VoidCallback? onOpenLocationSettings,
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
                onOpenDiagnostics: onOpenDiagnostics,
                onOpenBluetoothSettings: onOpenBluetoothSettings,
                onOpenLocationSettings: onOpenLocationSettings,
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
        onOpenDiagnostics: () => meshDiagnosticsOpened++,
        onOpenBluetoothSettings: () => bluetoothSettingsOpened++,
        onOpenLocationSettings: () => locationSettingsOpened++,
      );
      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('1 Peer'), findsOneWidget);
      expect(find.text('On'), findsNWidgets(2));
      final meshConnected = tileFill('status_tile_mesh');
      final btOn = tileFill('status_tile_bluetooth');
      final locOn = tileFill('status_tile_location');
      expect({meshConnected, btOn, locOn}.length, 3);

      await tester.tap(find.byKey(const ValueKey<String>('status_tile_mesh')));
      await tester.tap(
        find.byKey(const ValueKey<String>('status_tile_bluetooth')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('status_tile_location')),
      );
      expect(meshDiagnosticsOpened, 1);
      expect(bluetoothSettingsOpened, 1);
      expect(locationSettingsOpened, 1);

      await pumpMode(meshActive: true, peers: const {}, bt: false, loc: false);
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

      await pumpMode(meshActive: false, peers: const {}, bt: false, loc: false);
      expect(find.text('Offline'), findsOneWidget);
      expect(find.text('No Link'), findsOneWidget);
      final meshOffline = tileFill('status_tile_mesh');
      expect(meshOffline, isNot(meshConnected));
      expect(meshOffline, isNot(meshScanning));
    },
  );

  test('SosMessage multi-tag serialization preserves allTags and backward compatibility', () {
    const legacy = SosMessage(
      messageId: 'm-legacy',
      senderNode: 'NodeA',
      senderRole: 'Owner',
      isDirect: false,
      category: 'Safe',
      routeAsAlert: true,
      text: 'All clear',
      includesLocation: false,
      lat: null,
      lng: null,
      hopCount: 0,
      timestamp: '2026-12-07T08:00:00.000',
    );
    expect(legacy.allTags, ['Safe']);

    final multi = SosMessage(
      messageId: 'm-multi',
      senderNode: 'NodeA',
      senderRole: 'Owner',
      isDirect: true,
      category: 'SOS',
      tags: const ['SOS', 'Help', 'TeamTag'],
      routeAsAlert: false,
      text: 'Multi badge check',
      includesLocation: false,
      lat: null,
      lng: null,
      hopCount: 0,
      timestamp: '2026-12-07T08:01:00.000',
    );
    final decoded = SosMessage.fromBytes(multi.toBytes());
    expect(decoded, isNotNull);
    expect(decoded!.allTags, ['SOS', 'Help', 'TeamTag']);
    expect(decoded.routeAsAlert, isFalse);
    expect(decoded.isAlertItem, isFalse);
  });
}
