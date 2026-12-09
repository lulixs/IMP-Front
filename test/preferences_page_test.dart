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
import 'package:imp_app/screens/settings/preferences_page.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/app_shell.dart';
import 'package:imp_app/widgets/press_fill.dart';

// The Preferences page, opened from the name card: the employee's own theme and box number style.

void main() {
  // Every request the fake server got, as "METHOD path body"
  late List<String> requests;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'deviceToken': 'device-abc', 'sessionToken': 'session-xyz'});
    requests = [];
  });
  tearDown(appearance.reset);

  /// A fake server for preferences.md. PUT echoes back what it was sent, unless [failSave] is set.
  MockClient server({http.Response? failSave}) {
    return MockClient((request) async {
      requests.add('${request.method} ${request.url.path} ${request.body}');
      return switch ('${request.method} ${request.url.path}') {
        'PUT /api/preferences' => failSave ?? http.Response(request.body, 200),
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
        home: PreferencesPage(api: api, session: session),
      ),
    );
    await tester.pumpAndSettle();
    return session;
  }

  Finder themeButton(String label) =>
      find.descendant(of: find.byKey(const ValueKey('theme')), matching: find.text(label));

  testWidgets('Shows the name in a pill and only the employee\'s own preferences', (tester) async {
    await showPage(tester, masterMode: true);

    expect(find.text('Preferences'), findsWidgets); // the title, and the name card in the sidebar
    final pill = find.byKey(const ValueKey('name-pill'));
    expect(find.descendant(of: pill, matching: find.text('Dan Finkle')), findsOneWidget);
    expect((tester.widget<Container>(pill).decoration! as BoxDecoration).color, AppColors.navOn);
    expect(find.text('User Preferences'), findsOneWidget);
    expect(find.text('Box number display'), findsOneWidget);
    // The store settings are on their own page
    expect(find.text('Alert threshold'), findsNothing);
    expect(find.text('Default tablet theme'), findsNothing);
    expect(requests, isEmpty, reason: 'nothing to load: the preferences came with the sign-in');
  });

  testWidgets('Picking a theme saves it and switches the colors, Master mode or not', (tester) async {
    await showPage(tester);

    await tester.tap(themeButton('Nord'));
    await tester.pumpAndSettle();

    final put = requests.singleWhere((r) => r.startsWith('PUT /api/preferences'));
    expect(jsonDecode(put.substring('PUT /api/preferences '.length)), {'theme': 'nord', 'boxNumberFormat': 'short'});
    expect(appearance.theme, AppTheme.nord);
    expect(AppColors.page, AppPalette.nord.page);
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

    await tester.tap(themeButton('Nord'));
    await tester.pumpAndSettle();

    expect(appearance.theme, AppTheme.rift);
    expect(find.text('Choose a theme.'), findsOneWidget);
  });

  testWidgets('The name card says Preferences, with the slider icon, and opens this page', (tester) async {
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

    expect(find.text('Preferences'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    // The sliders beside Preferences, and the cog on the Store Settings item
    final link = find.ancestor(of: find.text('Preferences'), matching: find.byType(Row)).first;
    expect(find.descendant(of: link, matching: find.byIcon(Icons.tune)), findsOneWidget);
    expect(find.widgetWithIcon(PressFill, Icons.settings_outlined), findsOneWidget);

    await tester.tap(find.text('Dan Finkle'));
    await tester.pumpAndSettle();

    expect(find.byType(PreferencesPage), findsOneWidget);
  });
}
