import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/api_client.dart';
import 'package:imp_app/api/api_scope.dart';
import 'package:imp_app/api/auth_api.dart';
import 'package:imp_app/appearance.dart';
import 'package:imp_app/models/preferences.dart';
import 'package:imp_app/screens/settings/settings_page.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/app_shell.dart';

void main() {
  // Every request the fake server got, as "METHOD path body"
  late List<String> requests;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'deviceToken': 'device-abc', 'sessionToken': 'session-xyz'});
    requests = [];
  });
  tearDown(appearance.reset);

  const settingsJson = {
    'alertThresholdDays': 180,
    'idleTimeoutMinutes': 5,
    'sessionTokenHours': 12,
    'deviceTokenDays': 90,
  };

  /// A fake server for the two settings contracts. PUT echoes back what it was sent, unless [failSave] is set.
  MockClient server({http.Response? failSave}) {
    return MockClient((request) async {
      requests.add('${request.method} ${request.url.path} ${request.body}');
      return switch ('${request.method} ${request.url.path}') {
        'GET /api/settings' => http.Response(jsonEncode(settingsJson), 200),
        'PUT /api/settings' => failSave ?? http.Response(request.body, 200),
        'GET /api/preferences' => http.Response('{"theme": "core", "boxNumberFormat": "short"}', 200),
        'PUT /api/preferences' => failSave ?? http.Response(request.body, 200),
        // No box is stored too long under the new threshold
        'GET /api/alerts' => http.Response('{"alertThresholdDays": 200, "boxes": []}', 200),
        _ => http.Response('{"error": "This address doesn\'t exist on the server."}', 404),
      };
    });
  }

  Future<Session> showPage(WidgetTester tester, {bool masterMode = false, MockClient? client}) async {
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
        home: SettingsPage(api: api, session: session),
      ),
    );
    await tester.pumpAndSettle();
    return session;
  }

  TextField field(WidgetTester tester, int i) => tester.widget<TextField>(find.byKey(ValueKey('setting-$i')));

  testWidgets('Shows the store settings to everyone, read-only while Master mode is off', (tester) async {
    await showPage(tester);

    expect(requests, contains('GET /api/settings '));
    for (final (i, value) in [(0, '180'), (1, '5'), (2, '12'), (3, '90')]) {
      expect(field(tester, i).controller!.text, value);
      expect(field(tester, i).enabled, isFalse);
    }
    expect(find.text('Save settings'), findsNothing);
    expect(find.textContaining('Turn on Master mode to change them.'), findsOneWidget);
  });

  testWidgets('In Master mode the settings can be changed and saved together', (tester) async {
    await showPage(tester, masterMode: true);

    final save = find.widgetWithText(FilledButton, 'Save settings');
    expect(tester.widget<FilledButton>(save).onPressed, isNull, reason: 'nothing has changed yet');

    await tester.enterText(find.byKey(const ValueKey('setting-1')), '15');
    await tester.enterText(find.byKey(const ValueKey('setting-2')), '8');
    await tester.pump();
    // The button is under the four fields, below the bottom of the test screen until scrolled to.
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    final put = requests.singleWhere((r) => r.startsWith('PUT /api/settings'));
    expect(jsonDecode(put.substring('PUT /api/settings '.length)),
        {'alertThresholdDays': 180, 'idleTimeoutMinutes': 15, 'sessionTokenHours': 8, 'deviceTokenDays': 90});
    expect(find.text('Store settings saved.'), findsOneWidget);
  });

  testWidgets('Saving a new alert threshold counts the Alerts badge again at once', (tester) async {
    final session = await showPage(tester, masterMode: true);
    session.alertCount = 6;

    await tester.enterText(find.byKey(const ValueKey('setting-0')), '200');
    await tester.pump();
    final save = find.widgetWithText(FilledButton, 'Save settings');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(requests.last, 'GET /api/alerts ');
    expect(session.alertCount, 0);
  });

  testWidgets('Saving without changing the alert threshold leaves the badge alone', (tester) async {
    final session = await showPage(tester, masterMode: true);
    session.alertCount = 6;

    await tester.enterText(find.byKey(const ValueKey('setting-1')), '15');
    await tester.pump();
    final save = find.widgetWithText(FilledButton, 'Save settings');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(requests.where((r) => r.startsWith('GET /api/alerts')), isEmpty);
    expect(session.alertCount, 6);
  });

  testWidgets('A value outside its limits says so and stops Save', (tester) async {
    await showPage(tester, masterMode: true);

    await tester.enterText(find.byKey(const ValueKey('setting-1')), '90');
    await tester.pump();

    expect(find.text('1 to 60'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save settings')).onPressed, isNull);
  });

  testWidgets('A refused save shows the server sentence', (tester) async {
    await showPage(
      tester,
      masterMode: true,
      client: server(failSave: http.Response('{"error": "Turn on Master mode first."}', 403)),
    );

    await tester.enterText(find.byKey(const ValueKey('setting-0')), '200');
    await tester.pump();
    final save = find.widgetWithText(FilledButton, 'Save settings');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text('Turn on Master mode first.'), findsOneWidget);
  });

  testWidgets('Turning Master mode off puts back the saved values', (tester) async {
    final session = await showPage(tester, masterMode: true);

    await tester.enterText(find.byKey(const ValueKey('setting-0')), '200');
    session.masterMode = false;
    await tester.pumpAndSettle();

    expect(field(tester, 0).controller!.text, '180');
    expect(field(tester, 0).enabled, isFalse);
  });

  testWidgets('Picking a theme saves it and switches the colors, Master mode or not', (tester) async {
    await showPage(tester);

    await tester.tap(find.text('Nord'));
    await tester.pumpAndSettle();

    final put = requests.singleWhere((r) => r.startsWith('PUT /api/preferences'));
    expect(jsonDecode(put.substring('PUT /api/preferences '.length)), {'theme': 'nord', 'boxNumberFormat': 'short'});
    expect(appearance.theme, AppTheme.nord);
    expect(AppColors.page, AppPalette.nord.page);
  });

  testWidgets('A reply in the wrong shape shows why instead of spinning forever', (tester) async {
    await showPage(tester, client: MockClient((request) async => http.Response('{"something": "else"}', 200)));

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('The server sent back data that could not be read.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('Picking #0001 pads box numbers', (tester) async {
    await showPage(tester);

    await tester.tap(find.text('#0001'));
    await tester.pumpAndSettle();

    expect(appearance.boxNumberFormat, BoxNumberFormat.padded);
    expect(boxNumber(12), '#0012');
  });

  testWidgets('A refused preference save changes nothing and says why', (tester) async {
    await showPage(tester, client: server(failSave: http.Response('{"error": "Choose a theme."}', 400)));

    await tester.tap(find.text('Nord'));
    await tester.pumpAndSettle();

    expect(appearance.theme, AppTheme.rift);
    expect(find.text('Choose a theme.'), findsOneWidget);
  });

  testWidgets('Tapping the name card in the sidebar opens Settings', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = ApiClient(client: server());
    final session = Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(api));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        builder: (context, child) => ApiScope(api: api, child: child!),
        home: AppShell(session: session, active: Section.dashboard, child: const SizedBox()),
      ),
    );

    await tester.tap(find.text('Dan Finkle'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
  });
}
