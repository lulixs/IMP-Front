import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/api_client.dart';
import 'package:imp_app/api/auth_api.dart';
import 'package:imp_app/screens/devices/devices_page.dart';
import 'package:imp_app/screens/devices/devices_screen.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/box_helpers.dart';
import 'package:imp_app/widgets/common.dart';

http.Response reply(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// One tablet in the shape from IMP-Back's docs/api/devices.md.
Map<String, dynamic> deviceJson(int id, String name,
        {bool thisTablet = false, String? employee, bool elevated = false, String at = '2026-10-07T18:44:00Z'}) =>
    {
      'id': id,
      'name': name,
      'isThisTablet': thisTablet,
      'activeEmployee': employee == null ? null : {'id': id + 10, 'name': employee},
      'isElevated': elevated,
      'lastActivityAt': at,
    };

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  // A fake server for devices.md: the wireframe's two tablets plus one with no one signed in.
  late List<Map<String, dynamic>> devices;
  late List<String> requests;

  setUp(() {
    devices = [
      deviceJson(2, 'Front desk tablet', employee: 'Mabel'),
      deviceJson(1, 'Processing tablet', thisTablet: true, employee: 'Dipper', elevated: true),
      deviceJson(3, 'Warehouse tablet', at: '2026-10-05T12:00:00Z'),
    ];
    requests = [];
  });

  MockClient server() {
    return MockClient((request) async {
      final route = '${request.method} ${request.url.path}';
      requests.add(route);
      if (route == 'GET /api/devices') return reply({'devices': devices});
      return reply({'error': "This address doesn't exist on the server."}, 404);
    });
  }

  Future<Session> showScreen(WidgetTester tester, {bool masterMode = true, MockClient? client}) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = ApiClient(client: client ?? server());
    final session = Session(employeeId: 1, employeeName: 'Dipper', auth: AuthApi(api), masterMode: masterMode);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: DevicesScreen(api: api, session: session)));
    await tester.pumpAndSettle();
    return session;
  }

  /// The card holding [name], to look for text inside one tablet's card only.
  Finder card(String name) => find.ancestor(of: find.text(name), matching: find.byType(DeviceCard));

  Finder inCard(String name, String text) => find.descendant(of: card(name), matching: find.text(text));

  group('Master mode on', () {
    testWidgets('loads GET /api/devices once and shows a card per tablet, in the order sent', (tester) async {
      await showScreen(tester);

      expect(requests, ['GET /api/devices']);
      expect(find.byType(DeviceCard), findsNWidgets(3));
      final names = tester.widgetList<DeviceCard>(find.byType(DeviceCard)).map((c) => c.device.name).toList();
      expect(names, ['Front desk tablet', 'Processing tablet', 'Warehouse tablet']);
    });

    testWidgets('no note shows above the cards', (tester) async {
      await showScreen(tester);

      expect(find.byType(NoteBox), findsNothing);
    });

    // The pill itself, not the text inside it, which starts after the pill's padding. Only inside the cards, since
    // the sidebar has its own Master on tag.
    Rect pill(WidgetTester tester, String text) {
      final label = find.descendant(of: find.byType(DeviceCard), matching: find.text(text)).first;
      return tester.getRect(find.ancestor(of: label, matching: find.byType(Container)).first);
    }

    testWidgets('the tags sit under the name, Master first, then "This device", even when the name is long',
        (tester) async {
      devices[1] = deviceJson(1, 'Processing tablet by the back loading dock next to the donation drop-off door',
          thisTablet: true, employee: 'Dipper', elevated: true);
      await showScreen(tester);

      final name = tester.getRect(find.textContaining('Processing tablet by the back'));
      final master = pill(tester, 'Master on');
      final thisDevice = pill(tester, 'This device');
      expect(master.top, greaterThanOrEqualTo(name.bottom));
      expect(master.left, name.left);
      expect(thisDevice.top, master.top);
      expect(thisDevice.left, greaterThan(master.right));
      expect(tester.takeException(), isNull);
    });

    testWidgets('who is signed in sits in the top right, with the last activity under it', (tester) async {
      await showScreen(tester);

      final name = tester.getRect(find.text('Front desk tablet'));
      final label = tester.getRect(inCard('Front desk tablet', 'Active employee'));
      final employee = tester.getRect(inCard('Front desk tablet', 'Mabel'));
      final activity = tester.getRect(inCard('Front desk tablet', 'Last activity'));
      expect(label.top, name.top, reason: 'level with the tablet name');
      expect(label.left, greaterThan(name.right));
      expect(activity.top, greaterThan(employee.bottom));
      expect(activity.left, label.left);
    });

    testWidgets('a long tablet name wraps and does not push the right column', (tester) async {
      devices[1] = deviceJson(1, 'Processing tablet by the back loading dock next to the donation drop-off door',
          thisTablet: true, employee: 'Dipper', elevated: true);
      await showScreen(tester);

      final short = tester.getRect(inCard('Front desk tablet', 'Active employee'));
      final long = tester.getRect(find.descendant(
          of: card('Processing tablet by the back loading dock next to the donation drop-off door'),
          matching: find.text('Active employee')));
      expect(long.left, short.left, reason: 'the right column starts in the same place on every card');
      final name = tester.getRect(find.textContaining('Processing tablet by the back'));
      expect(name.right, lessThan(long.left));
      expect(name.height, greaterThan(40), reason: 'wrapped onto more than one line');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a long employee name wraps in its column and makes the card taller', (tester) async {
      devices[0] = deviceJson(2, 'Front desk tablet',
          employee: 'Maria Guadalupe Fernanda Lopez de la Cruz Hernandez Villanueva Rodriguez');
      await showScreen(tester);

      final employee = tester.getRect(find.textContaining('Maria Guadalupe'));
      final label = tester.getRect(inCard('Front desk tablet', 'Active employee'));
      expect(employee.left, label.left);
      expect(employee.height, greaterThan(30), reason: 'wrapped onto more than one line');
      // Warehouse tablet has a short name and no one signed in, so its card is the usual height
      expect(tester.getSize(card('Front desk tablet')).height,
          greaterThan(tester.getSize(card('Warehouse tablet')).height));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Master off is also under the name, at the start of the line', (tester) async {
      await showScreen(tester);

      final name = tester.getRect(find.text('Front desk tablet'));
      final master = pill(tester, 'Master off');
      expect(master.top, greaterThanOrEqualTo(name.bottom));
      expect(master.left, name.left);
    });

    testWidgets('"This device" shows only on the tablet showing the page', (tester) async {
      await showScreen(tester);

      expect(find.text('This device'), findsOneWidget);
      expect(inCard('Processing tablet', 'This device'), findsOneWidget);
    });

    testWidgets('each card says Master on or off, and who is signed in', (tester) async {
      await showScreen(tester);

      expect(inCard('Processing tablet', 'Master on'), findsOneWidget);
      expect(inCard('Processing tablet', 'Dipper'), findsOneWidget);
      expect(inCard('Front desk tablet', 'Master off'), findsOneWidget);
      expect(inCard('Front desk tablet', 'Mabel'), findsOneWidget);
      expect(inCard('Warehouse tablet', 'Master off'), findsOneWidget);
      expect(inCard('Warehouse tablet', 'No one signed in'), findsOneWidget);
    });

    testWidgets('last activity is the date and time in the tablet\'s time zone', (tester) async {
      await showScreen(tester);

      final at = DateTime.parse('2026-10-07T18:44:00Z');
      expect(inCard('Processing tablet', '${formatDate(at)} ${formatTime(at)}'), findsOneWidget);
    });

    testWidgets('a failed load shows the server\'s sentence, and Try again loads again', (tester) async {
      var fail = true;
      final client = MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');
        if (fail) return reply({'error': 'Something went wrong. Please try again later.'}, 500);
        return reply({'devices': devices});
      });
      await showScreen(tester, client: client);

      expect(find.text('Something went wrong. Please try again later.'), findsOneWidget);
      expect(find.byType(DeviceCard), findsNothing);

      fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.byType(DeviceCard), findsNWidgets(3));
      expect(requests, ['GET /api/devices', 'GET /api/devices']);
    });

    testWidgets('a reply the model can\'t read shows a sentence instead of loading forever', (tester) async {
      final client = MockClient((request) async => reply({'devices': [{'id': 'not a number'}]}));
      await showScreen(tester, client: client);

      expect(find.text('The tablets could not be read.'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });
  });

  group('Master mode off', () {
    testWidgets('shows only a note and asks the server nothing', (tester) async {
      await showScreen(tester, masterMode: false);

      expect(find.text('Turn on Master mode to see the tablets.'), findsOneWidget);
      expect(find.byType(DeviceCard), findsNothing);
      expect(requests, isEmpty);
    });

    testWidgets('turning Master mode on loads the list', (tester) async {
      final session = await showScreen(tester, masterMode: false);

      session.masterMode = true;
      await tester.pumpAndSettle();

      expect(requests, ['GET /api/devices']);
      expect(find.byType(DeviceCard), findsNWidgets(3));
    });

    testWidgets('turning Master mode off while the page is open clears the list', (tester) async {
      final session = await showScreen(tester);
      expect(find.byType(DeviceCard), findsNWidgets(3));

      session.masterMode = false;
      await tester.pumpAndSettle();

      expect(find.byType(DeviceCard), findsNothing);
      expect(find.text('Turn on Master mode to see the tablets.'), findsOneWidget);
    });
  });
}
