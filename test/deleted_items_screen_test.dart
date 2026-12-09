import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/api_client.dart';
import 'package:imp_app/api/auth_api.dart';
import 'package:imp_app/screens/boxes/sample_box.dart';
import 'package:imp_app/screens/deleted_items/deleted_items_screen.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';

/// A reply from the fake server. Sent as UTF-8 bytes, since the category symbols are emoji.
http.Response reply(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(body is String ? body : jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// A soft-deleted box in the shape from IMP-Back's docs/api/boxes.md. Deleted at midday UTC, so the date is the
/// same in any time zone the tests run in.
Map<String, dynamic> deletedBox(int id, {required String deletedAt, required Map<String, dynamic> category,
        String by = 'Thomas Anos'}) =>
    {
      ...sampleBox,
      'id': id,
      'category': category,
      'deletedAt': deletedAt,
      'deletedBy': {'id': 2, 'name': by},
    };

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  // A fake server for deleted-items.md. It keeps a real list, so a restore changes what the next GET returns.
  late List<Map<String, dynamic>> deleted;
  late List<String> requests;

  setUp(() {
    deleted = [
      deletedBox(20,
          deletedAt: '2026-12-05T17:00:00Z', by: 'Daniel Finkle', category: {'id': 3, 'name': 'Easter', 'symbol': '🐣'}),
      deletedBox(19, deletedAt: '2026-11-29T17:00:00Z', category: {'id': 4, 'name': 'Gems', 'symbol': null}),
    ];
    requests = [];
  });

  MockClient server() {
    return MockClient((request) async {
      final route = '${request.method} ${request.url.path}';
      requests.add(route);
      if (route == 'GET /api/deleted-boxes') return reply({'boxes': deleted});
      final restore = RegExp(r'^POST /api/deleted-boxes/(\d+)/restore$').firstMatch(route);
      if (restore != null) {
        final id = int.parse(restore.group(1)!);
        final box = deleted.where((b) => b['id'] == id).firstOrNull;
        if (box == null) return reply({'error': "This box isn't in Deleted Items."}, 404);
        deleted.remove(box);
        return reply({...box, 'deletedAt': null, 'deletedBy': null});
      }
      return reply({'error': "This address doesn't exist on the server."}, 404);
    });
  }

  Future<Session> showScreen(WidgetTester tester, {bool masterMode = true, MockClient? client}) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = ApiClient(client: client ?? server());
    final session = Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(api), masterMode: masterMode);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: DeletedItemsScreen(api: api, session: session)));
    await tester.pumpAndSettle();
    return session;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder restoreButtonFor(String boxText) => find.descendant(
        of: find.ancestor(of: find.text(boxText), matching: find.byType(Row)).first,
        matching: find.text('Restore'),
      );

  // The list

  testWidgets('Shows each deleted box with where it was and who deleted it (wireframe 13a)', (tester) async {
    await showScreen(tester);

    expect(find.text('Deleted Items'), findsWidgets); // the title, and the sidebar item
    expect(find.text('Box #20'), findsOneWidget);
    expect(find.text('🐣 Easter'), findsOneWidget);
    expect(find.text('Processing Center · A-2'), findsNWidgets(2));
    expect(find.text('Deleted 12/05/26 by Daniel Finkle'), findsOneWidget);
    expect(find.text('Box #19'), findsOneWidget);
    expect(find.text('Gems'), findsOneWidget, reason: 'a category with no emoji shows just its name');
    expect(find.text('Deleted 11/29/26 by Thomas Anos'), findsOneWidget);
    expect(find.text('Restore'), findsNWidgets(2));
    expect(find.text('Delete permanently'), findsNothing, reason: 'permanent delete is a next goal');
  });

  testWidgets('Says only that permanent delete isn\'t built yet, with no line under the title', (tester) async {
    await showScreen(tester);

    expect(find.text('Items cannot be permanently deleted yet.'), findsOneWidget);
    expect(find.textContaining('Master only'), findsNothing);
    expect(find.textContaining('Only deleted boxes appear here'), findsNothing);
  });

  testWidgets('Keeps the server\'s order, most recently deleted first', (tester) async {
    await showScreen(tester);

    final y20 = tester.getTopLeft(find.text('Box #20')).dy;
    final y19 = tester.getTopLeft(find.text('Box #19')).dy;
    expect(y20, lessThan(y19));
  });

  testWidgets('An empty list says there are no deleted boxes', (tester) async {
    deleted.clear();
    await showScreen(tester);

    expect(find.text('No deleted boxes.'), findsOneWidget);
  });

  testWidgets('A failed load shows the server\'s sentence and Try again loads it again', (tester) async {
    var fail = true;
    final client = MockClient((request) async {
      if (fail) return reply({'error': 'The server is busy.'}, 503);
      return reply({'boxes': deleted});
    });
    await showScreen(tester, client: client);

    expect(find.text('The server is busy.'), findsOneWidget);

    fail = false;
    await tap(tester, find.text('Try again'));

    expect(find.text('The server is busy.'), findsNothing);
    expect(find.text('Box #20'), findsOneWidget);
  });

  // Master mode

  testWidgets('With Master mode off, nothing is loaded and a note says to turn it on', (tester) async {
    await showScreen(tester, masterMode: false);

    expect(requests, isEmpty);
    expect(find.text('Turn on Master mode to see and restore deleted boxes.'), findsOneWidget);
    expect(find.text('Restore'), findsNothing);
  });

  testWidgets('Turning Master mode off clears the list, and turning it back on loads it again', (tester) async {
    final session = await showScreen(tester);

    session.masterMode = false;
    await tester.pumpAndSettle();
    expect(find.text('Box #20'), findsNothing);
    expect(find.text('Turn on Master mode to see and restore deleted boxes.'), findsOneWidget);

    session.masterMode = true;
    await tester.pumpAndSettle();
    expect(find.text('Box #20'), findsOneWidget);
    expect(requests.where((r) => r == 'GET /api/deleted-boxes'), hasLength(2));
  });

  // Restore

  testWidgets('Restore sends the request, says so, and the box leaves the list', (tester) async {
    await showScreen(tester);

    await tap(tester, restoreButtonFor('Box #19'));

    expect(requests, contains('POST /api/deleted-boxes/19/restore'));
    expect(find.text('Box #19 was restored.'), findsOneWidget);
    expect(find.text('Box #19'), findsNothing);
    expect(find.text('Box #20'), findsOneWidget);
    expect(requests.where((r) => r == 'GET /api/deleted-boxes'), hasLength(2));
  });

  testWidgets('A box someone else already restored shows the server\'s sentence and the list as it is now',
      (tester) async {
    await showScreen(tester);
    deleted.removeWhere((b) => b['id'] == 19); // another tablet restores it while this page is open

    await tap(tester, restoreButtonFor('Box #19'));

    expect(find.text("This box isn't in Deleted Items."), findsOneWidget);
    expect(find.text('Box #19'), findsNothing);
  });
}
