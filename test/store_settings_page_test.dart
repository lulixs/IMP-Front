import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/api_client.dart';
import 'package:imp_app/api/api_scope.dart';
import 'package:imp_app/api/auth_api.dart';
import 'package:imp_app/api/token_store.dart';
import 'package:imp_app/appearance.dart';
import 'package:imp_app/models/preferences.dart';
import 'package:imp_app/screens/settings/store_settings_page.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/app_shell.dart';
import 'package:imp_app/widgets/press_fill.dart';

// Store Settings, the Master page under Audit Log: the five store settings, saved together.

void main() {
  // Every request the fake server got, as "METHOD path body"
  late List<String> requests;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'deviceToken': 'device-abc', 'sessionToken': 'session-xyz'});
    requests = [];
  });
  tearDown(() {
    appearance.reset();
    appearance.useDefaultTabletTheme(AppTheme.rift);
  });

  const settingsJson = {
    'alertThresholdDays': 180,
    'idleTimeoutMinutes': 5,
    'sessionTokenHours': 12,
    'deviceTokenDays': 90,
    'defaultTabletTheme': 'rift',
  };

  /// A fake server for settings.md. PUT echoes back what it was sent, unless [failSave] is set.
  MockClient server({http.Response? failSave}) {
    return MockClient((request) async {
      requests.add('${request.method} ${request.url.path} ${request.body}');
      return switch ('${request.method} ${request.url.path}') {
        'GET /api/settings' => http.Response(jsonEncode(settingsJson), 200),
        'PUT /api/settings' => failSave ?? http.Response(request.body, 200),
        // No box is stored too long under the new threshold
        'GET /api/alerts' => http.Response('{"alertThresholdDays": 200, "boxes": []}', 200),
        _ => http.Response('{"error": "This address doesn\'t exist on the server."}', 404),
      };
    });
  }

  Future<Session> showPage(WidgetTester tester, {bool masterMode = true, MockClient? client}) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = ApiClient(client: client ?? server());
    final session = Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(api), masterMode: masterMode);
    // A signed-in employee on the new-employee defaults (Rift), as after sign-in
    appearance.apply(Preferences.defaults);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        builder: (context, child) => ApiScope(api: api, child: child!),
        home: StoreSettingsPage(api: api, session: session),
      ),
    );
    await tester.pumpAndSettle();
    return session;
  }

  TextField field(WidgetTester tester, int i) => tester.widget<TextField>(find.byKey(ValueKey('setting-$i')));

  final picker = find.byKey(const ValueKey('default-tablet-theme'));

  Finder tabletButton(String label) => find.descendant(of: picker, matching: find.text(label));

  SegmentedButton<AppTheme> tabletPicker(WidgetTester tester) => tester.widget<SegmentedButton<AppTheme>>(
        find.descendant(of: picker, matching: find.byType(SegmentedButton<AppTheme>)),
      );

  Future<void> save(WidgetTester tester) async {
    final button = find.widgetWithText(FilledButton, 'Save settings');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('Shows the five store settings, ready to change', (tester) async {
    await showPage(tester);

    expect(requests, contains('GET /api/settings '));
    expect(find.text('Store Settings'), findsWidgets); // the title, and the sidebar item
    expect(find.text('Global store settings are set for the entire store.'), findsOneWidget);
    for (final (i, value) in [(0, '180'), (1, '5'), (2, '12'), (3, '90')]) {
      expect(field(tester, i).controller!.text, value);
      expect(field(tester, i).enabled, isNot(false));
    }
    expect(
      find.text('How long a tablet can go untouched before the employee is automatically signed out'),
      findsOneWidget,
    );
    expect(tabletPicker(tester).selected, {AppTheme.rift});
    expect(tabletPicker(tester).onSelectionChanged, isNotNull);
    expect(find.byIcon(Icons.lock_outline), findsNothing, reason: 'no lock: only Master mode gets here');
  });

  testWidgets('The settings can be changed and saved together', (tester) async {
    await showPage(tester);

    final button = find.widgetWithText(FilledButton, 'Save settings');
    expect(tester.widget<FilledButton>(button).onPressed, isNull, reason: 'nothing has changed yet');

    await tester.enterText(find.byKey(const ValueKey('setting-1')), '15');
    await tester.enterText(find.byKey(const ValueKey('setting-2')), '8');
    await tester.pump();
    await save(tester);

    final put = requests.singleWhere((r) => r.startsWith('PUT /api/settings'));
    expect(jsonDecode(put.substring('PUT /api/settings '.length)), {
      'alertThresholdDays': 180,
      'idleTimeoutMinutes': 15,
      'sessionTokenHours': 8,
      'deviceTokenDays': 90,
      'defaultTabletTheme': 'rift',
    });
    expect(find.text('Store settings saved.'), findsOneWidget);
  });

  testWidgets('Saving a new alert threshold counts the Alerts badge again at once', (tester) async {
    final session = await showPage(tester);
    session.alertCount = 6;

    await tester.enterText(find.byKey(const ValueKey('setting-0')), '200');
    await tester.pump();
    await save(tester);

    expect(requests.last, 'GET /api/alerts ');
    expect(session.alertCount, 0);
  });

  testWidgets('Saving without changing the alert threshold leaves the badge alone', (tester) async {
    final session = await showPage(tester);
    session.alertCount = 6;

    await tester.enterText(find.byKey(const ValueKey('setting-1')), '15');
    await tester.pump();
    await save(tester);

    expect(requests.where((r) => r.startsWith('GET /api/alerts')), isEmpty);
    expect(session.alertCount, 6);
  });

  testWidgets('A value outside its limits says so and stops Save', (tester) async {
    await showPage(tester);

    await tester.enterText(find.byKey(const ValueKey('setting-1')), '90');
    await tester.pump();

    expect(find.text('1 to 60'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save settings')).onPressed, isNull);
  });

  testWidgets('A refused save shows the server sentence', (tester) async {
    await showPage(tester, client: server(failSave: http.Response('{"error": "Turn on Master mode first."}', 403)));

    await tester.enterText(find.byKey(const ValueKey('setting-0')), '200');
    await tester.pump();
    await save(tester);

    expect(find.text('Turn on Master mode first.'), findsOneWidget);
  });

  testWidgets('Saving a default tablet theme sends it, and the signed-out screens use its dark version', (
    tester,
  ) async {
    await showPage(tester);

    await tester.ensureVisible(tabletButton('Nord'));
    await tester.tap(tabletButton('Nord'));
    await tester.pump();
    await save(tester);

    final put = requests.singleWhere((r) => r.startsWith('PUT /api/settings'));
    expect(jsonDecode(put.substring('PUT /api/settings '.length))['defaultTabletTheme'], 'nord');
    expect(appearance.defaultTabletTheme, AppTheme.nord);
    expect(await TokenStore().readDefaultTabletTheme(), 'nord', reason: 'kept for the next start');
    // The employee keeps their own theme until they sign out
    expect(AppColors.page, AppPalette.rift.page);
    appearance.reset();
    expect(AppColors.page, AppPalette.nordDark.page);
  });

  testWidgets('A saved reply without the default tablet theme says so, and keeps the picked theme', (tester) async {
    // A server that doesn't have the setting yet: it saves the four numbers and answers without the theme
    final oldServer = MockClient((request) async {
      requests.add('${request.method} ${request.url.path} ${request.body}');
      final settings = Map<String, dynamic>.of(settingsJson)..remove('defaultTabletTheme');
      return switch ('${request.method} ${request.url.path}') {
        'GET /api/settings' => http.Response(jsonEncode(settingsJson), 200),
        _ => http.Response(jsonEncode(settings), 200),
      };
    });
    await showPage(tester, client: oldServer);

    await tester.ensureVisible(tabletButton('Nord'));
    await tester.tap(tabletButton('Nord'));
    await tester.pump();
    await save(tester);

    expect(find.text('The server sent back data that could not be read.'), findsOneWidget);
    expect(tabletPicker(tester).selected, {AppTheme.nord}, reason: 'not turned back to Rift');
    expect(appearance.defaultTabletTheme, AppTheme.rift, reason: 'nothing was saved, so the sign-in screens stay');
  });

  testWidgets('A reply in the wrong shape shows why instead of spinning forever', (tester) async {
    await showPage(tester, client: MockClient((request) async => http.Response('{"something": "else"}', 200)));

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('The server sent back data that could not be read.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('Turning Master mode off shows only a note, and puts back the saved values', (tester) async {
    final session = await showPage(tester);
    await tester.enterText(find.byKey(const ValueKey('setting-0')), '200');
    await tester.ensureVisible(tabletButton('Core'));
    await tester.tap(tabletButton('Core'));
    await tester.pump();

    session.masterMode = false;
    await tester.pumpAndSettle();
    expect(find.text('Turn on Master mode to change the store settings.'), findsOneWidget);
    expect(find.byKey(const ValueKey('setting-0')), findsNothing);

    session.masterMode = true;
    await tester.pumpAndSettle();
    expect(field(tester, 0).controller!.text, '180');
    expect(tabletPicker(tester).selected, {AppTheme.rift});
    expect(requests.where((r) => r.startsWith('PUT')), isEmpty);
  });

  group('In the sidebar', () {
    Future<Session> showShell(WidgetTester tester, {required bool masterMode}) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = ApiClient(client: server());
      final session = Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(api), masterMode: masterMode);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          builder: (context, child) => ApiScope(api: api, child: child!),
          home: AppShell(session: session, active: Section.dashboard, child: const SizedBox()),
        ),
      );
      return session;
    }

    final item = find.widgetWithText(PressFill, 'Store Settings');

    testWidgets('Store Settings is the last Master page, under Audit Log', (tester) async {
      await showShell(tester, masterMode: true);

      final audit = tester.getTopLeft(find.widgetWithText(PressFill, 'Audit Log')).dy;
      expect(tester.getTopLeft(item).dy, greaterThan(audit));
    });

    testWidgets('in Master mode it opens the Store Settings page', (tester) async {
      await showShell(tester, masterMode: true);

      await tester.tap(item);
      await tester.pumpAndSettle();

      expect(find.byType(StoreSettingsPage), findsOneWidget);
    });

    testWidgets('with Master mode off it is locked, and asks to turn Master mode on', (tester) async {
      await showShell(tester, masterMode: false);

      await tester.tap(item);
      await tester.pumpAndSettle();

      expect(find.text('Turn on Master mode?'), findsOneWidget);
      expect(find.textContaining('Store Settings on this tablet'), findsOneWidget);
      expect(find.byType(StoreSettingsPage), findsNothing);
    });
  });
}
