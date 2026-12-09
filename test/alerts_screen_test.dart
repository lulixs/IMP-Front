import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/api_client.dart';
import 'package:imp_app/api/api_scope.dart';
import 'package:imp_app/api/auth_api.dart';
import 'package:imp_app/models/alert_list.dart';
import 'package:imp_app/screens/alerts/alerts_screen.dart';
import 'package:imp_app/screens/boxes/box_screen.dart';
import 'package:imp_app/screens/boxes/boxes_page.dart';
import 'package:imp_app/screens/boxes/sample_box.dart';
import 'package:imp_app/screens/dashboard/dashboard_page.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/app_shell.dart';
import 'package:imp_app/widgets/common.dart';

/// A reply from the fake server. Sent as UTF-8 bytes, since the category symbols are emoji.
http.Response reply(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(body is String ? body : jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// The sample data's seven alerts, oldest first, as the definition of done lists them.
const sampleOrder = [4, 1, 2, 3, 16, 14, 6];
const sampleDays = [360, 320, 318, 300, 250, 205, 190];

Map<String, dynamic> alertBox(int id, int days) => {...sampleBox, 'id': id, 'daysStored': days, 'storedTooLong': true};

Map<String, dynamic> alertsJson([List<int> ids = sampleOrder]) => {
      'alertThresholdDays': 180,
      'boxes': [for (var i = 0; i < ids.length; i++) alertBox(ids[i], sampleDays[i])],
    };

void main() {
  // Every request the fake server got, as "METHOD path"
  late List<String> requests;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'deviceToken': 'device-abc', 'sessionToken': 'session-xyz'});
    requests = [];
  });

  /// A fake server. [alerts] answers GET /api/alerts, and the box and its dropdown lists are answered for openBox.
  MockClient server({http.Response Function()? alerts}) {
    return MockClient((request) async {
      requests.add('${request.method} ${request.url.path}');
      final path = request.url.path;
      if (path == '/api/alerts') return alerts?.call() ?? reply(alertsJson());
      if (path == '/api/categories') return reply({'categories': sampleCategories});
      if (path == '/api/buildings') return reply({'buildings': sampleBuildings});
      if (path.startsWith('/api/boxes/')) return reply(alertBox(int.parse(path.split('/').last), 300));
      return reply({'error': "This address doesn't exist on the server."}, 404);
    });
  }

  Future<Session> show(WidgetTester tester, Widget Function(ApiClient api, Session session) page,
      {required MockClient client}) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = ApiClient(client: client);
    final session = Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(api));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        builder: (context, child) => ApiScope(api: api, child: child!),
        home: page(api, session),
      ),
    );
    await tester.pumpAndSettle();
    return session;
  }

  Future<Session> showAlerts(WidgetTester tester, {MockClient? client}) =>
      show(tester, (api, session) => AlertsScreen(api: api, session: session), client: client ?? server());

  /// The number on the Alerts button's badge, or null when it is hidden.
  String? badge(WidgetTester tester) {
    final badges = tester.widgetList<Badge>(find.byType(Badge)).where((b) => b.isLabelVisible);
    if (badges.isEmpty) return null;
    return ((badges.single.label!) as Text).data;
  }

  testWidgets('With the sample data, lists #4, #1, #2, #3, #16, #14, and #6 in that order, and the badge says 7',
      (tester) async {
    final session = await showAlerts(tester);

    final shown = tester.widgetList<BoxRow>(find.byType(BoxRow)).map((row) => row.box.id).toList();
    expect(shown, sampleOrder);
    expect(find.text('7 boxes have been stored longer than 180 days'), findsOneWidget);
    expect(session.alertCount, 7);
    expect(badge(tester), '7');
    expect(requests, ['GET /api/alerts']);
  });

  testWidgets('One box says box, not boxes', (tester) async {
    await showAlerts(tester, client: server(alerts: () => reply(alertsJson([4]))));

    expect(find.text('1 box has been stored longer than 180 days'), findsOneWidget);
    expect(badge(tester), '1');
  });

  test('A 1-day threshold says day, not days', () {
    final alerts = AlertList.fromJson({'alertThresholdDays': 1, 'boxes': <Object>[]});

    expect(AlertsPage.subtitle(alerts), 'No boxes have been stored longer than 1 day');
  });

  testWidgets('There is no note explaining the threshold above the list', (tester) async {
    await showAlerts(tester);

    expect(find.byType(NoteBox), findsNothing);
    expect(find.textContaining('The alert threshold is'), findsNothing);
  });

  testWidgets('No alerts says so, and the badge is hidden', (tester) async {
    final session = await showAlerts(tester, client: server(alerts: () => reply(alertsJson([]))));

    expect(find.text('No boxes have been stored longer than 180 days'), findsOneWidget);
    expect(find.text('No boxes are stored too long.'), findsOneWidget);
    expect(find.byType(BoxRow), findsNothing);
    expect(session.alertCount, 0);
    expect(badge(tester), isNull);
  });

  testWidgets('Tapping a box opens it with openBox, and the list loads again when the Box page closes',
      (tester) async {
    await showAlerts(tester);

    await tester.tap(find.text('Box #16'));
    await tester.pumpAndSettle();

    expect(requests, contains('GET /api/boxes/16'));
    expect(find.byType(BoxScreen), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    expect(find.byType(AlertsScreen), findsOneWidget);
    expect(requests.where((r) => r == 'GET /api/alerts'), hasLength(2));
  });

  testWidgets('A failed load shows the server sentence, and Try again loads the list', (tester) async {
    var fail = true;
    await showAlerts(
      tester,
      client: server(alerts: () => fail ? reply({'error': 'The server is busy.'}, 503) : reply(alertsJson())),
    );

    expect(find.text('The server is busy.'), findsOneWidget);
    expect(find.byType(BoxRow), findsNothing);

    fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('The server is busy.'), findsNothing);
    expect(find.byType(BoxRow), findsNWidgets(7));
  });

  testWidgets('A reply in the wrong shape says so instead of spinning forever', (tester) async {
    final original = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {};
    try {
      await showAlerts(tester, client: server(alerts: () => reply({'something': 'else'})));
    } finally {
      debugPrint = original;
    }

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('The alerts could not be read.'), findsOneWidget);
  });

  testWidgets("The bottom bar's Alerts button opens the Alerts page", (tester) async {
    await show(
      tester,
      (api, session) => AppShell(session: session, active: Section.boxes, child: const SizedBox()),
      client: server(),
    );
    expect(badge(tester), isNull, reason: 'nothing has loaded the count yet');

    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertsScreen), findsOneWidget);
    expect(badge(tester), '7');
  });

  testWidgets("The dashboard sets the badge from its categories' stored-too-long counts", (tester) async {
    final client = MockClient((request) async => reply({
          'alertThresholdDays': 180,
          'categories': [
            {'id': 1, 'name': 'Christmas', 'symbol': null, 'full': 3, 'half': 1, 'empty': 0, 'storedTooLong': 3},
            {'id': 2, 'name': 'Halloween', 'symbol': null, 'full': 1, 'half': 1, 'empty': 1, 'storedTooLong': 4},
            {'id': 3, 'name': 'Summer', 'symbol': null, 'full': 2, 'half': 0, 'empty': 0, 'storedTooLong': 0},
          ],
        }));
    final session = await show(tester, (api, session) => DashboardPage(api: api, session: session), client: client);

    expect(session.alertCount, 7);
    expect(badge(tester), '7');
  });
}
