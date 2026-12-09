import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/api_client.dart';
import 'package:imp_app/api/auth_api.dart';
import 'package:imp_app/screens/audit_log/audit_log_list.dart';
import 'package:imp_app/screens/audit_log/audit_log_screen.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';

http.Response reply(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// An entry in the shape from IMP-Back's docs/api/audit-log.md. Entry 60, the newest, is a Master mode delete of
/// a category. The rest are box edits. Midday UTC, so the date is the same in any time zone.
Map<String, dynamic> entry(int id) => {
      'id': id,
      'timestamp': '2026-12-05T17:00:00Z',
      'employee': {'id': 1, 'name': id == 60 ? 'Mabel' : 'Dipper'},
      'isElevated': id == 60,
      'device': {'id': 1, 'name': 'Processing tablet'},
      'action': id == 60 ? 'PERMANENTLY_DELETED' : 'EDITED',
      'targetType': id == 60 ? 'CATEGORY' : 'BOX',
      'targetId': id,
      'targetLabel': id == 60 ? 'Tools' : '#$id',
      'details': null,
    };

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  late List<String> requests;
  setUp(() => requests = []);

  // A fake server with 60 entries, sent 50 at a time, newest first
  Future<http.Response> handle(http.Request request) async {
    requests.add(request.url.toString());
    final before = int.tryParse(request.url.queryParameters['before'] ?? '') ?? 61;
    final older = [for (var id = before - 1; id >= 1; id--) id];
    final page = older.take(50).toList();
    return reply({
      'entries': [for (final id in page) entry(id)],
      'nextBefore': older.length > 50 ? page.last : null,
    });
  }

  MockClient server() => MockClient(handle);

  Future<Session> showScreen(WidgetTester tester, {bool masterMode = true, MockClient? client}) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = ApiClient(client: client ?? server());
    final session = Session(employeeId: 1, employeeName: 'Dipper', auth: AuthApi(api), masterMode: masterMode);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: AuditLogScreen(api: api, session: session)));
    await tester.pumpAndSettle();
    return session;
  }

  testWidgets('Shows the newest entry first, with each column from wireframe 14', (tester) async {
    await showScreen(tester);

    expect(find.text('Timestamp'), findsOneWidget);
    expect(find.text('Mabel'), findsOneWidget);
    expect(find.text('Yes'), findsOneWidget, reason: 'only entry 60 was made in Master mode');
    expect(find.text('Permanently deleted'), findsOneWidget);
    expect(find.text('Category Tools'), findsOneWidget);
    expect(find.text('Box #59'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Category Tools')).dy, lessThan(tester.getTopLeft(find.text('Box #59')).dy));
    expect(requests, ['http://localhost:5000/api/audit-log']);
  });

  testWidgets('Times show in the tablet\'s own time zone, as the wireframe writes them', (tester) async {
    // 5:41 PM on this machine, sent the way the server sends it: in UTC, with a Z
    final sent = DateTime(2026, 12, 5, 17, 41).toUtc().toIso8601String();
    final client = MockClient((request) async => reply({
          'entries': [
            {...entry(60), 'timestamp': sent},
          ],
          'nextBefore': null,
        }));
    await showScreen(tester, client: client);

    expect(find.text('12/05/26\n5:41 PM'), findsOneWidget);
  });

  testWidgets('An action and a target type the app doesn\'t know still load with the rest', (tester) async {
    final client = MockClient((request) async => reply({
          'entries': [
            {...entry(60), 'action': 'ARCHIVED', 'targetType': 'SHELF', 'targetLabel': 'A3'},
            entry(59),
          ],
          'nextBefore': null,
        }));
    await showScreen(tester, client: client);

    expect(find.text('Archived'), findsOneWidget);
    expect(find.text('Shelf A3'), findsOneWidget);
    expect(find.text('Box #59'), findsOneWidget, reason: 'the other entries load too');
    expect(find.text('The audit log could not be read.'), findsNothing);
  });

  testWidgets('Scrolling to the end loads the older entries', (tester) async {
    await showScreen(tester);

    // Box #1 is on the second page, the last one
    await tester.scrollUntilVisible(find.text('Box #1'), 500, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();

    expect(requests.last, endsWith('/api/audit-log?before=11'));
    expect(find.text('Box #1'), findsOneWidget);
    expect(requests, hasLength(2), reason: 'nextBefore was null, so nothing more is asked for');
    expect(find.textContaining('cannot be edited'), findsNothing, reason: 'no note under the last entry');
    expect(find.textContaining('Master only'), findsNothing, reason: 'no line under the title');
  });

  testWidgets('A failed load shows the server\'s sentence and Try again loads it again', (tester) async {
    var fail = true;
    final client = MockClient((request) async {
      if (fail) return reply({'error': 'The server is busy.'}, 503);
      return handle(request);
    });
    await showScreen(tester, client: client);

    expect(find.text('The server is busy.'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('The server is busy.'), findsNothing);
    expect(find.text('Category Tools'), findsOneWidget);
  });

  testWidgets('With Master mode off, nothing is loaded and a note says to turn it on', (tester) async {
    final session = await showScreen(tester, masterMode: false);

    expect(requests, isEmpty);
    expect(find.text('Turn on Master mode to see the audit log.'), findsOneWidget);

    session.masterMode = true;
    await tester.pumpAndSettle();
    expect(find.text('Category Tools'), findsOneWidget);
  });

  testWidgets('Turning Master mode off clears the list, and turning it back on loads it again', (tester) async {
    final session = await showScreen(tester);
    expect(find.text('Category Tools'), findsOneWidget);

    session.masterMode = false;
    await tester.pumpAndSettle();
    expect(find.text('Category Tools'), findsNothing);
    expect(find.text('Timestamp'), findsNothing, reason: 'the whole table goes, not just the rows');
    expect(find.text('Turn on Master mode to see the audit log.'), findsOneWidget);

    session.masterMode = true;
    await tester.pumpAndSettle();
    expect(find.text('Category Tools'), findsOneWidget);
    expect(requests, hasLength(2), reason: 'it loads again from the newest entry');
  });

  testWidgets('Entries are read only: no edit or delete, and tapping a row does nothing', (tester) async {
    await showScreen(tester);

    // Anything tappable inside the table. The sidebar has its own buttons, so look only inside the page.
    final tappable = find.descendant(
      of: find.byType(AuditLogList),
      matching: find.byWidgetPredicate(
          (w) => w is ButtonStyleButton || w is IconButton || w is InkWell || w is GestureDetector),
    );
    expect(tappable, findsNothing, reason: 'Story_16: entries cannot be edited or deleted');
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Delete'), findsNothing);

    await tester.tap(find.text('Category Tools'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(requests, hasLength(1), reason: 'a tap sends nothing to the server');
  });

  // Each request waits until the test lets it through, so a test can decide which reply lands first
  late List<Completer<void>> gates;

  Future<Session> showHeldScreen(WidgetTester tester) async {
    gates = [];
    final client = MockClient((request) async {
      final gate = Completer<void>();
      gates.add(gate);
      await gate.future;
      return handle(request);
    });
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = ApiClient(client: client);
    final session = Session(employeeId: 1, employeeName: 'Dipper', auth: AuthApi(api), masterMode: true);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: AuditLogScreen(api: api, session: session)));
    await tester.pump();
    return session;
  }

  testWidgets('A reply that arrives after Master mode is turned off is dropped', (tester) async {
    final session = await showHeldScreen(tester);

    // Master mode goes off while the first page is on its way, then the page arrives
    session.masterMode = false;
    await tester.pump();
    gates[0].complete();
    await tester.pump();
    await tester.pump();

    // Turned back on, the old page must not show while the new one loads
    session.masterMode = true;
    await tester.pump();
    expect(find.text('Category Tools'), findsNothing, reason: 'the late reply was dropped');
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    gates[1].complete();
    await tester.pumpAndSettle();
    expect(find.text('Category Tools'), findsOneWidget);
  });

  testWidgets('Off and back on while a page is on its way: only the newest load counts', (tester) async {
    final session = await showHeldScreen(tester);

    // Off and on again before the first reply lands, which starts a second load
    session.masterMode = false;
    await tester.pump();
    session.masterMode = true;
    await tester.pump();
    expect(gates, hasLength(2));

    // The first, older reply lands. Master mode is on again, but it belongs to a load that was cleared.
    gates[0].complete();
    await tester.pump();
    await tester.pump();
    expect(find.text('Category Tools'), findsNothing, reason: 'only the newest load is shown');

    gates[1].complete();
    await tester.pumpAndSettle();
    expect(find.text('Category Tools'), findsOneWidget);
  });
}
