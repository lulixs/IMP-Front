import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/api_client.dart';
import 'package:imp_app/api/api_scope.dart';
import 'package:imp_app/api/auth_api.dart';
import 'package:imp_app/models/box.dart';
import 'package:imp_app/models/building.dart';
import 'package:imp_app/models/category.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';

/// One box in the shape from IMP-Back's docs/api/boxes.md.
Map<String, dynamic> boxJson({
  int id = 6789,
  int categoryId = 1,
  String category = 'Coats',
  String? symbol,
  int buildingId = 2,
  String building = 'Processing Center',
  String letter = 'A',
  int level = 2,
  String fullness = 'FULL',
  bool racked = true,
  int days = 266,
  String? deletedAt,
}) => {
  'id': id,
  'category': {'id': categoryId, 'name': category, 'symbol': symbol},
  'building': {'id': buildingId, 'name': building},
  'shelfLetter': letter,
  'shelfLevel': level,
  'fullness': fullness,
  'notes': null,
  'isRacked': racked,
  'rackedSince': '2026-01-14',
  'daysStored': days,
  'storedTooLong': false,
  'createdAt': '2025-12-03T14:32:00Z',
  'createdBy': {'id': 1, 'name': 'Daniel Finkle'},
  'lastUpdatedAt': null,
  'lastUpdatedBy': null,
  'deletedAt': deletedAt,
  'deletedBy': deletedAt == null ? null : {'id': 1, 'name': 'Daniel Finkle'},
};

Box box({
  int id = 6789,
  String category = 'Coats',
  String building = 'Processing Center',
  String letter = 'A',
  int level = 2,
  String fullness = 'FULL',
  bool racked = true,
  int days = 266,
}) => Box.fromJson(
  boxJson(id: id, category: category, building: building, letter: letter, level: level, fullness: fullness, racked: racked, days: days),
);

const categoriesJson = {
  'categories': [
    {'id': 1, 'name': 'Coats', 'symbol': null},
    {'id': 2, 'name': 'Christmas', 'symbol': '🎄'},
  ],
};
const buildingsJson = {
  'buildings': [
    {'id': 1, 'name': 'Sales Store'},
    {'id': 2, 'name': 'Processing Center'},
  ],
};
const dashboardJson = {
  'alertThresholdDays': 180,
  'categories': [
    {'id': 1, 'name': 'Coats', 'symbol': null, 'full': 3, 'half': 2, 'empty': 1, 'storedTooLong': 2},
  ],
};

final testCategories = [
  const Category(id: 1, name: 'Coats', symbol: null),
  const Category(id: 2, name: 'Christmas', symbol: '🎄'),
];
final testBuildings = [
  const Building(id: 1, name: 'Sales Store'),
  const Building(id: 2, name: 'Processing Center'),
];

/// A JSON reply. The charset matters: without it the http package can't encode the emoji in a symbol.
http.Response ok(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

/// An error reply with the server's sentence, like IMP-Back's shared error shape (D-165).
http.Response errorReply(int status, String message, {String? code}) =>
    ok({'error': message, 'code': ?code}, status);

/// Today as the Boxes API writes a date, from the tablet's clock like the New Box page.
String todayIso() {
  final n = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${n.year.toString().padLeft(4, '0')}-${two(n.month)}-${two(n.day)}';
}

/// A tablet-sized screen, so nothing is cut off by the test window's default 800 x 600.
void useScreen(WidgetTester tester, [Size size = const Size(1400, 1200)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Pumps for a while in small steps, for flows with page transitions and snack bars.
Future<void> pumpFor(WidgetTester tester, [int milliseconds = 1000]) async {
  for (var i = 0; i < milliseconds ~/ 50; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Keeps debugPrint's output of an error shown on purpose out of the test results.
Future<void> withoutDebugPrint(Future<void> Function() body) async {
  final original = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) {};
  try {
    await body();
  } finally {
    debugPrint = original;
  }
}

/// Opens a dropdown and taps one of its items.
Future<void> pickFromDropdown(WidgetTester tester, Finder dropdown, String item) async {
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

/// Fills in the New Box form. A null argument leaves that field alone.
Future<void> fillNewBoxForm(
  WidgetTester tester, {
  String? category = 'Coats',
  String? building = 'Processing Center',
  String? letter = 'a',
  int? level = 2,
  String? fullness = 'Full',
  String? notes,
}) async {
  final dropdowns = find.byType(DropdownButtonFormField<int>);
  if (category != null) await pickFromDropdown(tester, dropdowns.at(0), category);
  if (building != null) await pickFromDropdown(tester, dropdowns.at(1), building);
  // The text fields in order: storage date, shelf letter, notes
  final fields = find.byType(TextField);
  if (letter != null) await tester.enterText(fields.at(1), letter);
  if (notes != null) await tester.enterText(fields.at(2), notes);
  if (level != null) {
    await tester.tap(find.descendant(of: find.byType(SegmentedButton<int>), matching: find.text('$level')));
  }
  if (fullness != null) {
    await tester.tap(find.descendant(of: find.byType(SegmentedButton<Fullness>), matching: find.text(fullness)));
  }
  await tester.pump();
}

/// A stand-in for IMP-Back. Answers the endpoints the Boxes screens use, and remembers every request.
/// Set one of the `on...` handlers to answer that endpoint differently.
class FakeServer {
  FakeServer({List<Map<String, dynamic>>? boxes}) : boxes = boxes ?? [boxJson()];

  /// What `GET /api/boxes` returns.
  List<Map<String, dynamic>> boxes;

  /// Boxes that `GET /api/boxes/{id}` can return besides the ones in [boxes]. A created box is added here.
  final Map<int, Map<String, dynamic>> boxById = {};

  Future<http.Response> Function(http.Request)? onBoxList;
  Future<http.Response> Function(http.Request)? onCategories;
  Future<http.Response> Function(http.Request)? onBuildings;
  Future<http.Response> Function(http.Request)? onCreate;

  final List<http.Request> requests = [];

  late final MockClient client = MockClient(_handle);
  late final ApiClient api = ApiClient(client: client);

  Session session() => Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(api));

  /// The app around a page: the shared ApiClient above it, as ImpApp does.
  Widget app(Widget home) => ApiScope(api: api, child: MaterialApp(theme: buildTheme(), home: home));

  /// The address of each `GET /api/boxes` so far, with its search and filters.
  List<Uri> get boxListGets => [
    for (final r in requests)
      if (r.method == 'GET' && r.url.path.endsWith('/api/boxes')) r.url,
  ];

  int count(String method, String pathEnd) =>
      requests.where((r) => r.method == method && r.url.path.endsWith(pathEnd)).length;

  Future<http.Response> _handle(http.Request r) async {
    requests.add(r);
    final path = r.url.path;

    if (path.endsWith('/api/categories')) return (onCategories ?? (_) async => ok(categoriesJson))(r);
    if (path.endsWith('/api/buildings')) return (onBuildings ?? (_) async => ok(buildingsJson))(r);
    if (path.endsWith('/api/dashboard')) return ok(dashboardJson);

    if (path.endsWith('/api/boxes')) {
      if (r.method == 'POST') {
        if (onCreate != null) return onCreate!(r);
        final created = boxJson(id: 7001);
        boxById[7001] = created;
        return ok(created, 201);
      }
      if (onBoxList != null) return onBoxList!(r);
      return ok({'boxes': boxes});
    }

    final match = RegExp(r'/api/boxes/(\d+)$').firstMatch(path);
    if (match != null) {
      final id = int.parse(match.group(1)!);
      final found = boxById[id] ?? boxes.where((b) => b['id'] == id).firstOrNull;
      return found == null ? errorReply(404, 'Box not found.') : ok(found);
    }
    return errorReply(404, 'Unexpected request: ${r.method} $path');
  }
}
