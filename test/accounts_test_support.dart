import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/api_client.dart';
import 'package:imp_app/api/api_scope.dart';
import 'package:imp_app/api/auth_api.dart';
import 'package:imp_app/models/employee_account.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';

import 'box_test_support.dart';

/// One employee in the shape from IMP-Back's docs/api/accounts.md.
Map<String, dynamic> employeeJson({
  int id = 2,
  String name = 'Mabel',
  bool activated = true,
  String? lastSignInAt = '2026-10-07T12:00:00Z',
}) => {'id': id, 'name': name, 'isActivated': activated, 'lastSignInAt': lastSignInAt};

/// The employees most tests start with. Noon UTC keeps the date the same in every time zone that matters.
List<Map<String, dynamic>> defaultEmployees() => [
  employeeJson(id: 1, name: 'Dipper', lastSignInAt: '2026-10-07T12:00:00Z'),
  employeeJson(id: 2, name: 'Mabel', lastSignInAt: '2026-10-07T12:00:00Z'),
  employeeJson(id: 3, name: 'Stan', lastSignInAt: '2026-10-06T12:00:00Z'),
  employeeJson(id: 4, name: 'Soos', activated: false, lastSignInAt: '2026-09-25T12:00:00Z'),
  employeeJson(id: 5, name: 'Wendy', lastSignInAt: null),
];

/// The same people as models, for tests of the page on its own.
List<EmployeeAccount> sampleEmployees() => [for (final e in defaultEmployees()) EmployeeAccount.fromJson(e)];

const nameTakenSentence = 'An employee with this name already exists. Choose another name.';
const noSuchEmployeeSentence = "This employee doesn't exist.";
const ownAccountSentence = "You can't deactivate the account you're signed in with.";
const masterModeSentence = 'Turn on Master mode first.';

/// A stand-in for IMP-Back's employee endpoints. It keeps the list in memory and changes it the way the real
/// server would, so a reload after Add, Edit, Deactivate or Reactivate shows the result. It also answers the
/// dashboard and category lists, so the sidebar tests can move between pages. Every request is remembered.
/// Set one of the `on...` handlers to answer that endpoint differently.
class FakeAccountsServer {
  FakeAccountsServer({List<Map<String, dynamic>>? employees}) : employees = employees ?? defaultEmployees();

  /// What `GET /api/employees` returns. Changed by the other endpoints.
  List<Map<String, dynamic>> employees;

  int _nextId = 100;

  Future<http.Response> Function(http.Request)? onList;
  Future<http.Response> Function(http.Request)? onAdd;
  Future<http.Response> Function(http.Request)? onEdit;
  Future<http.Response> Function(http.Request)? onDeactivate;
  Future<http.Response> Function(http.Request)? onReactivate;

  final List<http.Request> requests = [];

  late final MockClient client = MockClient(_handle);
  late final ApiClient api = ApiClient(client: client);

  /// The sign-in. Employee 1 is signed in, with Master mode on unless [master] is false.
  Session session({bool master = true, int employeeId = 1, String name = 'Dan Finkle'}) {
    final session = Session(employeeId: employeeId, employeeName: name, auth: AuthApi(api));
    session.masterMode = master;
    return session;
  }

  /// The app around a page: the shared ApiClient above it, as ImpApp does.
  Widget app(Widget home) => ApiScope(api: api, child: MaterialApp(theme: buildTheme(), home: home));

  /// The requests with this method whose address ends with [pathEnd].
  List<http.Request> sent(String method, String pathEnd) =>
      requests.where((r) => r.method == method && r.url.path.endsWith(pathEnd)).toList();

  int count(String method, String pathEnd) => sent(method, pathEnd).length;

  /// The JSON body of a request, or null if it had none.
  static Map<String, dynamic>? bodyOf(http.Request r) =>
      r.body.isEmpty ? null : jsonDecode(r.body) as Map<String, dynamic>;

  Map<String, dynamic>? _find(int id) => employees.where((e) => e['id'] == id).firstOrNull;

  Future<http.Response> _handle(http.Request r) async {
    requests.add(r);
    final path = r.url.path;

    if (path.endsWith('/api/dashboard')) return ok(dashboardJson);
    // Turning Master mode on or off always works here. The app shell tests cover a refused password.
    if (path.endsWith('/api/master-mode')) return http.Response('', 204);
    if (path.endsWith('/api/buildings')) return ok(buildingsJson);
    if (path.endsWith('/api/boxes')) return ok({'boxes': <Object>[]});
    if (path.endsWith('/api/devices')) {
      return ok({
        'devices': [
          {'id': 1, 'name': 'Processing tablet', 'isThisTablet': true, 'activeEmployee': {'id': 1, 'name': 'Dan Finkle'},
            'isElevated': true, 'lastActivityAt': '2026-10-07T18:44:00Z'},
        ],
      });
    }
    if (path.endsWith('/api/settings')) {
      return ok({
        'alertThresholdDays': 180,
        'idleTimeoutMinutes': 5,
        'sessionTokenHours': 12,
        'deviceTokenDays': 90,
        'defaultTabletTheme': 'rift',
      });
    }
    if (path.endsWith('/api/categories')) {
      return ok({
        'categories': [
          {'id': 1, 'name': 'Coats', 'symbol': null, 'activeBoxCount': 2, 'deletedBoxCount': 0},
        ],
      });
    }

    if (path.endsWith('/api/employees')) {
      if (r.method == 'POST') {
        if (onAdd != null) return onAdd!(r);
        final body = bodyOf(r)!;
        final created = employeeJson(id: _nextId++, name: body['name'] as String, lastSignInAt: null);
        employees.add(created);
        return ok(created, 201);
      }
      if (onList != null) return onList!(r);
      return ok({'employees': employees});
    }

    final action = RegExp(r'/api/employees/(\d+)/(deactivate|reactivate)$').firstMatch(path);
    if (action != null) {
      final deactivate = action.group(2) == 'deactivate';
      final custom = deactivate ? onDeactivate : onReactivate;
      if (custom != null) return custom(r);
      final found = _find(int.parse(action.group(1)!));
      if (found == null) return errorReply(404, noSuchEmployeeSentence);
      found['isActivated'] = !deactivate;
      return ok(found);
    }

    final one = RegExp(r'/api/employees/(\d+)$').firstMatch(path);
    if (one != null && r.method == 'PUT') {
      if (onEdit != null) return onEdit!(r);
      final found = _find(int.parse(one.group(1)!));
      if (found == null) return errorReply(404, noSuchEmployeeSentence);
      found['name'] = bodyOf(r)!['name'];
      return ok(found);
    }

    return errorReply(404, 'Unexpected request: ${r.method} $path');
  }
}
