import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/api_client.dart';
import 'package:imp_app/api/api_scope.dart';
import 'package:imp_app/api/auth_api.dart';
import 'package:imp_app/screens/buildings/buildings_screen.dart';
import 'package:imp_app/screens/login/master_login_page.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/app_shell.dart';
import 'package:imp_app/widgets/boxes_in_the_way.dart';

// The 409 sentence from IMP-Back docs/api/buildings.md
const inUse =
    'Boxes are stored within this building. Move stored boxes to another building in order to proceed.';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  // A fake server for buildings.md. It keeps a real list, so adding and removing change what the next GET returns.
  // Old Annex has boxes, so the server refuses to remove it, like the real one.
  late List<Map<String, dynamic>> buildings;
  late List<String> requests;
  late List<Object?> bodies;

  setUp(() {
    buildings = [
      {'id': 1, 'name': 'Back Garage', 'activeBoxCount': 0, 'deletedBoxCount': 0},
      {'id': 2, 'name': 'Old Annex', 'activeBoxCount': 1, 'deletedBoxCount': 1},
    ];
    requests = [];
    bodies = [];
  });

  MockClient server({http.Response? listReply}) {
    return MockClient((request) async {
      final route = '${request.method} ${request.url.path}';
      requests.add(route);
      if (request.body.isNotEmpty) bodies.add(jsonDecode(request.body));
      if (route == 'GET /api/buildings') {
        return listReply ?? http.Response(jsonEncode({'buildings': buildings}), 200);
      }
      if (route == 'POST /api/buildings') {
        final name = (jsonDecode(request.body) as Map)['name'] as String;
        if (buildings.any((b) => (b['name'] as String).toLowerCase() == name.toLowerCase())) {
          return http.Response('{"error":"A building with this name already exists. Choose another name."}', 409);
        }
        buildings.add({'id': 9, 'name': name, 'activeBoxCount': 0, 'deletedBoxCount': 0});
        return http.Response('{"id":9,"name":"$name"}', 201);
      }
      if (route == 'DELETE /api/buildings/2') {
        return http.Response(
          jsonEncode({
            'error': inUse,
            'details': {
              'boxes': [
                {'id': 6398, 'isDeleted': true},
                {'id': 6411, 'isDeleted': false},
              ],
            },
          }),
          409,
        );
      }
      if (route == 'POST /api/master-mode') return http.Response('', 204);
      if (route.startsWith('DELETE /api/buildings/')) {
        final id = int.parse(request.url.pathSegments.last);
        if (!buildings.any((b) => b['id'] == id)) {
          return http.Response('{"error":"This building doesn\'t exist."}', 404);
        }
        buildings.removeWhere((b) => b['id'] == id);
        return http.Response('', 204);
      }
      return http.Response('{"error":"This address doesn\'t exist on the server."}', 404);
    });
  }

  Future<Session> showScreen(WidgetTester tester, {bool masterMode = true, MockClient? client}) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = ApiClient(client: client ?? server());
    final session = Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(api), masterMode: masterMode);
    await tester.pumpWidget(
      MaterialApp(theme: buildTheme(), home: BuildingsScreen(api: api, session: session)),
    );
    await tester.pumpAndSettle();
    return session;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder removeButtonFor(String name) => find.descendant(
        of: find.ancestor(of: find.text(name), matching: find.byType(Row)).first,
        matching: find.text('Remove'),
      );

  // The list

  testWidgets('Shows each building with its box counts (wireframe 11a)', (tester) async {
    await showScreen(tester);

    // Titled like its sidebar item, with no line under the title
    expect(find.text('Buildings'), findsNWidgets(2));
    expect(find.text('Building Management'), findsNothing);
    expect(find.textContaining('Master only'), findsNothing);
    expect(find.text('Removing buildings is permanent.'), findsOneWidget);
    expect(find.text('Back Garage'), findsOneWidget);
    expect(find.text('0 boxes'), findsOneWidget);
    expect(find.text('Old Annex'), findsOneWidget);
    expect(find.text('2 boxes (1 deleted)'), findsOneWidget);
    expect(find.text('Remove'), findsNWidgets(2));
    expect(find.byTooltip('Add building'), findsOneWidget);
  });

  testWidgets('With Master mode off, the list and Remove show but + is hidden', (tester) async {
    await showScreen(tester, masterMode: false);

    expect(find.text('Back Garage'), findsOneWidget);
    expect(find.text('Remove'), findsNWidgets(2));
    expect(find.byTooltip('Add building'), findsNothing);
    expect(find.text('Turn on Master mode to add or remove buildings.'), findsOneWidget);
  });

  testWidgets('Turning Master mode off while the page is open hides + and keeps Remove', (tester) async {
    final session = await showScreen(tester);

    session.masterMode = false;
    await tester.pumpAndSettle();

    expect(find.text('Remove'), findsNWidgets(2));
    expect(find.byTooltip('Add building'), findsNothing);
  });

  testWidgets('Remove with Master mode off asks to turn it on, and Cancel removes nothing', (tester) async {
    await showScreen(tester, masterMode: false);

    await tap(tester, removeButtonFor('Back Garage'));
    expect(find.text('Turn on Master mode?'), findsOneWidget);

    await tap(tester, find.widgetWithText(OutlinedButton, 'Cancel'));
    expect(find.text('Turn on Master mode?'), findsNothing);
    expect(find.text('Remove Back Garage?'), findsNothing);
    expect(requests.where((r) => r.startsWith('DELETE')), isEmpty);
  });

  testWidgets('Remove with Master mode off goes on to the removal once the Master Account signs in', (tester) async {
    final session = await showScreen(tester, masterMode: false);

    await tap(tester, removeButtonFor('Back Garage'));
    await tap(tester, find.text('Turn on'));
    expect(find.byType(MasterLoginPage), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'store@example.org');
    await tester.enterText(fields.at(1), 'master123');
    await tap(tester, find.widgetWithText(FilledButton, 'Sign In'));

    expect(session.masterMode, isTrue);
    expect(find.text('Remove Back Garage?'), findsOneWidget, reason: 'no second tap on Remove');
  });

  testWidgets('A failed load shows the server\'s sentence and Try again loads it again', (tester) async {
    var fail = true;
    final client = MockClient((request) async {
      if (fail) return http.Response('{"error":"The server is busy."}', 503);
      return http.Response(jsonEncode({'buildings': buildings}), 200);
    });
    await showScreen(tester, client: client);

    expect(find.text('The server is busy.'), findsOneWidget);

    fail = false;
    await tap(tester, find.text('Try again'));

    expect(find.text('The server is busy.'), findsNothing);
    expect(find.text('Back Garage'), findsOneWidget);
  });

  // Add building (11b)

  testWidgets('Add building sends the name, closes, and the new building shows in the list', (tester) async {
    await showScreen(tester);

    await tap(tester, find.byTooltip('Add building'));
    expect(find.text('Add building'), findsNWidgets(2)); // the title and the button
    await tester.enterText(find.byType(TextField), '  Warehouse 2  ');
    await tap(tester, find.widgetWithText(FilledButton, 'Add building'));

    expect(requests, contains('POST /api/buildings'));
    expect(bodies, [
      {'name': 'Warehouse 2'},
    ]);
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Warehouse 2'), findsOneWidget, reason: 'the list was loaded again');
    expect(requests.where((r) => r == 'GET /api/buildings'), hasLength(2));
  });

  testWidgets('A blank name is caught in the popup, without asking the server', (tester) async {
    await showScreen(tester);

    await tap(tester, find.byTooltip('Add building'));
    await tester.enterText(find.byType(TextField), '   ');
    await tap(tester, find.widgetWithText(FilledButton, 'Add building'));

    expect(find.text('Enter a building name.'), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
    expect(requests, isNot(contains('POST /api/buildings')));
  });

  testWidgets('A name over 100 characters is caught in the popup', (tester) async {
    await showScreen(tester);

    await tap(tester, find.byTooltip('Add building'));
    await tester.enterText(find.byType(TextField), 'x' * 101);
    await tap(tester, find.widgetWithText(FilledButton, 'Add building'));

    expect(find.text('Building names can be at most 100 characters.'), findsOneWidget);
    expect(requests, isNot(contains('POST /api/buildings')));
  });

  testWidgets('A name that exists shows the server\'s sentence and the popup stays open', (tester) async {
    await showScreen(tester);

    await tap(tester, find.byTooltip('Add building'));
    await tester.enterText(find.byType(TextField), 'back garage');
    await tap(tester, find.widgetWithText(FilledButton, 'Add building'));

    expect(find.text('A building with this name already exists. Choose another name.'), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
  });

  testWidgets('Cancel closes Add building without sending anything', (tester) async {
    await showScreen(tester);

    await tap(tester, find.byTooltip('Add building'));
    await tester.enterText(find.byType(TextField), 'Warehouse 2');
    await tap(tester, find.text('Cancel'));

    expect(find.byType(Dialog), findsNothing);
    expect(requests, isNot(contains('POST /api/buildings')));
  });

  // Remove (11c and 11a)

  testWidgets('Remove asks first, then removes the building', (tester) async {
    await showScreen(tester);

    await tap(tester, removeButtonFor('Back Garage'));
    expect(find.text('Remove Back Garage?'), findsOneWidget);
    expect(find.textContaining('No boxes use this building.'), findsOneWidget);

    await tap(tester, find.text('Remove building'));

    expect(requests, contains('DELETE /api/buildings/1'));
    expect(find.text('Back Garage'), findsNothing, reason: 'the list was loaded again');
    expect(find.text('Back Garage was removed.'), findsOneWidget);
  });

  testWidgets('Cancel on Remove sends nothing', (tester) async {
    await showScreen(tester);

    await tap(tester, removeButtonFor('Back Garage'));
    await tap(tester, find.text('Cancel'));

    expect(requests.where((r) => r.startsWith('DELETE')), isEmpty);
    expect(find.text('Back Garage'), findsOneWidget);
  });

  testWidgets('A building with boxes skips the question and lists the boxes in the way (wireframe 11a)',
      (tester) async {
    await showScreen(tester);

    await tap(tester, removeButtonFor('Old Annex'));

    expect(find.text('Remove Old Annex?'), findsNothing, reason: 'it cannot be removed, so it is not offered');
    expect(requests, contains('DELETE /api/buildings/2'));
    expect(find.text('Cannot remove building'), findsOneWidget);
    expect(find.text(inUse), findsOneWidget);
    expect(find.byType(BoxesInTheWayList), findsOneWidget);
    expect(find.text('Box #6398'), findsOneWidget);
    expect(find.text('soft-deleted'), findsOneWidget);
    expect(find.text('Box #6411'), findsOneWidget);
    expect(find.text('active'), findsOneWidget);

    await tap(tester, find.text('OK'));
    expect(find.text('Old Annex'), findsOneWidget, reason: 'it was not removed');
  });

  testWidgets('Remove checks the counts again first: a building emptied since the list loaded is asked about',
      (tester) async {
    buildings.add({'id': 3, 'name': 'Storage Trailer', 'activeBoxCount': 4, 'deletedBoxCount': 1});
    await showScreen(tester);
    expect(find.text('5 boxes (1 deleted)'), findsOneWidget);
    // Another tablet moved every box out
    buildings.last['activeBoxCount'] = 0;
    buildings.last['deletedBoxCount'] = 0;

    await tap(tester, removeButtonFor('Storage Trailer'));

    expect(find.text('Remove Storage Trailer?'), findsOneWidget);
    expect(requests.where((r) => r.startsWith('DELETE')), isEmpty, reason: 'nothing is removed without asking');
  });

  testWidgets('A building someone else already removed says so, and the list is up to date', (tester) async {
    await showScreen(tester);
    buildings.removeWhere((b) => b['id'] == 1); // removed on another tablet

    await tap(tester, removeButtonFor('Back Garage'));

    expect(find.text("This building doesn't exist."), findsOneWidget);
    expect(find.text('Back Garage'), findsNothing);
    expect(find.text('Remove Back Garage?'), findsNothing);
    expect(requests.where((r) => r.startsWith('DELETE')), isEmpty);
  });

  // The sidebar

  testWidgets('In Master mode, the sidebar\'s Buildings item opens this page', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = ApiClient(client: server());
    final session = Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(api), masterMode: true);
    await tester.pumpWidget(
      ApiScope(
        api: api,
        child: MaterialApp(
          theme: buildTheme(),
          home: AppShell(session: session, active: Section.dashboard, child: const Text('Page: dashboard')),
        ),
      ),
    );

    await tap(tester, find.text('Buildings'));

    expect(find.byType(BuildingsScreen), findsOneWidget);
    expect(find.text('Buildings'), findsNWidgets(2));
    expect(find.text('Back Garage'), findsOneWidget);
  });
}
