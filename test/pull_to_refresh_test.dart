import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/api_client.dart';
import 'package:imp_app/api/api_scope.dart';
import 'package:imp_app/api/auth_api.dart';
import 'package:imp_app/screens/accounts/accounts_screen.dart';
import 'package:imp_app/screens/alerts/alerts_screen.dart';
import 'package:imp_app/screens/audit_log/audit_log_screen.dart';
import 'package:imp_app/screens/boxes/boxes_screen.dart';
import 'package:imp_app/screens/buildings/buildings_screen.dart';
import 'package:imp_app/screens/categories/categories_screen.dart';
import 'package:imp_app/screens/dashboard/dashboard_page.dart';
import 'package:imp_app/screens/deleted_items/deleted_items_screen.dart';
import 'package:imp_app/screens/devices/devices_screen.dart';
import 'package:imp_app/screens/settings/store_settings_page.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';

import 'accounts_test_support.dart' show defaultEmployees;
import 'box_test_support.dart';

// Pull to refresh on every sidebar page, Search (the Boxes page), and Alerts: pulling the list down asks the
// server again. On the Master pages it only works in Master mode, since with it off there is nothing to load.

/// A fake server that answers every list the pages load, and counts the requests.
class _Server {
  final List<String> requests = [];

  late final ApiClient api = ApiClient(client: MockClient(_handle));

  int count(String path) => requests.where((r) => r == 'GET $path').length;

  Future<http.Response> _handle(http.Request r) async {
    final path = r.url.path;
    requests.add('${r.method} $path');
    return switch (path) {
      '/api/dashboard' => ok(dashboardJson),
      '/api/categories' => ok({
          'categories': [
            {'id': 1, 'name': 'Coats', 'symbol': null, 'activeBoxCount': 2, 'deletedBoxCount': 0},
          ],
        }),
      '/api/buildings' => ok({
          'buildings': [
            {'id': 2, 'name': 'Processing Center', 'activeBoxCount': 2, 'deletedBoxCount': 0},
          ],
        }),
      '/api/boxes' => ok({'boxes': [boxJson()]}),
      '/api/alerts' => ok({'alertThresholdDays': 180, 'boxes': [boxJson()]}),
      '/api/employees' => ok({'employees': defaultEmployees()}),
      '/api/devices' => ok({
          'devices': [
            {'id': 1, 'name': 'Processing tablet', 'isThisTablet': true, 'activeEmployee': {'id': 1, 'name': 'Dipper'},
              'isElevated': true, 'lastActivityAt': '2026-10-07T18:44:00Z'},
          ],
        }),
      '/api/deleted-boxes' => ok({'boxes': [boxJson(id: 19, deletedAt: '2026-11-29T17:00:00Z')]}),
      '/api/audit-log' => ok({'entries': <Object>[], 'nextBefore': null}),
      '/api/settings' => ok({
          'alertThresholdDays': 180,
          'idleTimeoutMinutes': 5,
          'sessionTokenHours': 12,
          'deviceTokenDays': 90,
          'defaultTabletTheme': 'rift',
        }),
      _ => errorReply(404, "This address doesn't exist on the server."),
    };
  }
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<_Server> show(WidgetTester tester, Widget Function(ApiClient api, Session session) page,
      {bool master = true}) async {
    useScreen(tester, const Size(1280, 900));
    final s = _Server();
    final session = Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(s.api), masterMode: master);
    await tester.pumpWidget(
      ApiScope(api: s.api, child: MaterialApp(theme: buildTheme(), home: page(s.api, session))),
    );
    await tester.pumpAndSettle();
    return s;
  }

  /// Drags the page's list down, as a finger or mouse would, and waits for the reload to finish.
  Future<void> pullDown(WidgetTester tester) async {
    final list = find.descendant(of: find.byType(RefreshIndicator), matching: find.byType(Scrollable)).first;
    await tester.fling(list, const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
  }

  // Each page, the address it loads, and how to show it
  final pages = <String, (String, Widget Function(ApiClient, Session))>{
    'Dashboard': ('/api/dashboard', (api, s) => DashboardPage(api: api, session: s)),
    'Boxes': ('/api/boxes', (api, s) => BoxesScreen(api: api, session: s)),
    'Search': ('/api/boxes', (api, s) => BoxesScreen(api: api, session: s, focusSearch: true)),
    'Categories': ('/api/categories', (api, s) => CategoriesScreen(api: api, session: s)),
    'Accounts': ('/api/employees', (api, s) => AccountsScreen(api: api, session: s)),
    'Buildings': ('/api/buildings', (api, s) => BuildingsScreen(api: api, session: s)),
    'Devices': ('/api/devices', (api, s) => DevicesScreen(api: api, session: s)),
    'Deleted Items': ('/api/deleted-boxes', (api, s) => DeletedItemsScreen(api: api, session: s)),
    'Audit Log': ('/api/audit-log', (api, s) => AuditLogScreen(api: api, session: s)),
    'Store Settings': ('/api/settings', (api, s) => StoreSettingsPage(api: api, session: s)),
    'Alerts': ('/api/alerts', (api, s) => AlertsScreen(api: api, session: s)),
  };

  for (final MapEntry(key: name, value: (path, page)) in pages.entries) {
    testWidgets('$name: pulling down loads it again', (tester) async {
      final s = await show(tester, page);
      expect(s.count(path), 1, reason: 'loaded once on opening');

      await pullDown(tester);

      expect(s.count(path), 2);
      expect(tester.takeException(), isNull);
    });
  }

  for (final name in ['Accounts', 'Devices', 'Deleted Items', 'Audit Log', 'Store Settings']) {
    testWidgets('$name: with Master mode off there is nothing to pull', (tester) async {
      await show(tester, pages[name]!.$2, master: false);

      expect(find.byType(RefreshIndicator), findsNothing);
    });
  }

  testWidgets('Boxes: pulling also loads the category and building filters again', (tester) async {
    final s = await show(tester, pages['Boxes']!.$2);

    await pullDown(tester);

    expect(s.count('/api/categories'), 2);
    expect(s.count('/api/buildings'), 2);
  });

  testWidgets('Boxes: "No boxes match." can be pulled too', (tester) async {
    useScreen(tester, const Size(1280, 900));
    final s = _Server();
    var boxes = <Object>[];
    final client = MockClient((r) async {
      if (r.url.path == '/api/boxes') {
        s.requests.add('GET /api/boxes');
        return ok({'boxes': boxes});
      }
      return s._handle(r);
    });
    final api = ApiClient(client: client);
    final session = Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(api), masterMode: true);
    await tester.pumpWidget(
      ApiScope(api: api, child: MaterialApp(theme: buildTheme(), home: BoxesScreen(api: api, session: session))),
    );
    await tester.pumpAndSettle();
    expect(find.text('No boxes match.'), findsOneWidget);

    boxes = [boxJson()];
    await pullDown(tester);

    expect(s.count('/api/boxes'), 2);
    expect(find.text('No boxes match.'), findsNothing);
  });

  testWidgets('Store Settings: with unsaved changes, pulling keeps them and says to save first', (tester) async {
    final s = await show(tester, pages['Store Settings']!.$2);
    await tester.enterText(find.byType(TextField).first, '200');
    await tester.pump();

    await pullDown(tester);

    expect(s.count('/api/settings'), 1);
    expect(find.text('Save settings first, or your changes would be lost.'), findsOneWidget);
    expect(find.widgetWithText(TextField, '200'), findsOneWidget);
  });

  testWidgets('only the pull spinner shows while pulling, not the thin loading bar too', (tester) async {
    useScreen(tester, const Size(1280, 900));
    final s = _Server();
    // The second list is held back until the test lets it go, so the page can be checked while it waits
    final held = Completer<void>();
    final client = MockClient((r) async {
      if (r.url.path == '/api/devices' && s.count('/api/devices') == 1) await held.future;
      return s._handle(r);
    });
    final api = ApiClient(client: client);
    final session = Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(api), masterMode: true);
    await tester.pumpWidget(
      ApiScope(api: api, child: MaterialApp(theme: buildTheme(), home: DevicesScreen(api: api, session: session))),
    );
    await tester.pumpAndSettle();

    final list = find.descendant(of: find.byType(RefreshIndicator), matching: find.byType(Scrollable)).first;
    await tester.fling(list, const Offset(0, 400), 1000);
    // Let the drag finish and the reload start, then check while the server is still holding the answer
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(s.count('/api/devices'), 1, reason: 'the reload has not been answered yet');
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    held.complete();
    await tester.pumpAndSettle();
    expect(s.count('/api/devices'), 2);
  });
}
