import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:imp_app/api/api_client.dart';
import 'package:imp_app/api/auth_api.dart';
import 'package:imp_app/models/building.dart';
import 'package:imp_app/models/category.dart';
import 'package:imp_app/models/category_list_item.dart';
import 'package:imp_app/screens/boxes/new_box_page.dart';
import 'package:imp_app/screens/categories/categories_screen.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';

// The sentences from IMP-Back docs/api/categories.md
const nameTaken = 'A category with this name already exists. Choose another name.';
const inUse =
    'Boxes still use this category. Move the active boxes to another category. Restore and move the deleted boxes, or delete them permanently.';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  // A fake server for categories.md. It keeps a real list, so adding, editing, and deleting change what the next GET
  // returns. Coats has boxes and Easter Baskets has only a soft-deleted one, so both are in use. Spring Decor is free.
  late List<Map<String, dynamic>> categories;
  late List<String> requests;
  late List<Object?> bodies;

  // When set, DELETE answers with this instead of removing the category, as if the list on screen were out of date
  http.Response? deleteReply;

  // How many of the next GETs fail with a 500
  late int failLoads;

  setUp(() {
    categories = [
      {'id': 1, 'name': 'Coats', 'symbol': '🧥', 'activeBoxCount': 12, 'deletedBoxCount': 1},
      {'id': 2, 'name': 'Easter Baskets', 'symbol': null, 'activeBoxCount': 0, 'deletedBoxCount': 1},
      {'id': 3, 'name': 'Spring Decor', 'symbol': '🌷', 'activeBoxCount': 0, 'deletedBoxCount': 0},
    ];
    requests = [];
    bodies = [];
    deleteReply = null;
    failLoads = 0;
  });

  // A JSON reply in UTF-8, like the real server's. A plain http.Response(String) is Latin-1 and can't hold an emoji.
  http.Response reply(Object? json, int status) => http.Response.bytes(
        utf8.encode(jsonEncode(json)),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  bool nameIsTaken(String name, {int? except}) =>
      categories.any((c) => c['id'] != except && (c['name'] as String).toLowerCase() == name.toLowerCase());

  MockClient server() {
    return MockClient((request) async {
      final route = '${request.method} ${request.url.path}';
      requests.add(route);
      if (request.body.isNotEmpty) bodies.add(jsonDecode(request.body));
      if (route == 'GET /api/categories') {
        if (failLoads > 0) {
          failLoads--;
          return reply({'error': 'The server had a problem. Try again.'}, 500);
        }
        return reply({'categories': categories}, 200);
      }
      if (route == 'POST /api/categories') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final name = body['name'] as String;
        if (nameIsTaken(name)) return reply({'error': nameTaken}, 409);
        final added = {'id': 10, 'name': name, 'symbol': body['symbol']};
        categories.add({...added, 'activeBoxCount': 0, 'deletedBoxCount': 0});
        return reply(added, 201);
      }
      if (request.method == 'PUT' && request.url.path.startsWith('/api/categories/')) {
        final id = int.parse(request.url.pathSegments.last);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final name = body['name'] as String;
        if (nameIsTaken(name, except: id)) return reply({'error': nameTaken}, 409);
        final c = categories.firstWhere((c) => c['id'] == id);
        c['name'] = name;
        c['symbol'] = body['symbol'];
        return reply({'id': id, 'name': name, 'symbol': body['symbol']}, 200);
      }
      if (request.method == 'DELETE' && request.url.path.startsWith('/api/categories/')) {
        if (deleteReply != null) return deleteReply!;
        final id = int.parse(request.url.pathSegments.last);
        categories.removeWhere((c) => c['id'] == id);
        return http.Response('', 204);
      }
      return http.Response('{"error":"This address doesn\'t exist on the server."}', 404);
    });
  }

  Future<Session> showScreen(WidgetTester tester, {bool masterMode = true}) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = ApiClient(client: server());
    final session = Session(employeeId: 1, employeeName: 'Dan Finkle', auth: AuthApi(api), masterMode: masterMode);
    await tester.pumpWidget(
      MaterialApp(theme: buildTheme(), home: CategoriesScreen(api: api, session: session)),
    );
    await tester.pumpAndSettle();
    return session;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  // The row that shows [name], and its Edit and Delete buttons
  Finder rowFor(String name) => find
      .ancestor(of: find.text(name), matching: find.byWidgetPredicate((w) => w.runtimeType.toString() == '_CategoryRow'))
      .first;
  Finder deleteFor(String name) =>
      find.descendant(of: rowFor(name), matching: find.widgetWithText(OutlinedButton, 'Delete'));
  Finder editFor(String name) => find.descendant(of: rowFor(name), matching: find.widgetWithText(OutlinedButton, 'Edit'));
  Finder locksInRows() => find.descendant(
        of: find.byWidgetPredicate((w) => w.runtimeType.toString() == '_CategoryRow'),
        matching: find.byIcon(Icons.lock_outline),
      );
  bool canTap(WidgetTester tester, Finder button) => tester.widget<OutlinedButton>(button).onPressed != null;

  // The list

  testWidgets('Shows each category with its symbol and active box count (wireframe 08a)', (tester) async {
    await showScreen(tester);

    expect(requests, ['GET /api/categories']);
    expect(find.text('3 categories'), findsOneWidget);
    expect(find.text('🧥'), findsOneWidget);
    expect(find.text('Coats'), findsOneWidget);
    expect(find.text('🌷'), findsOneWidget);
    expect(find.text('Spring Decor'), findsOneWidget);
    expect(find.text('0 active boxes'), findsOneWidget);
    expect(find.byTooltip('New category'), findsOneWidget);
  });

  testWidgets('With Master mode off, every Delete is locked and nothing says "in use"', (tester) async {
    await showScreen(tester, masterMode: false);

    for (final name in ['Coats', 'Easter Baskets', 'Spring Decor']) {
      expect(canTap(tester, deleteFor(name)), isFalse, reason: name);
      expect(canTap(tester, editFor(name)), isTrue, reason: name);
    }
    expect(locksInRows(), findsNWidgets(3));
    expect(find.text('12 active boxes'), findsOneWidget);
    expect(find.textContaining('in use'), findsNothing);
  });

  testWidgets('With Master mode on, a category with any box, even a deleted one, cannot be deleted (08b)',
      (tester) async {
    await showScreen(tester);

    expect(find.text('12 active boxes · in use, cannot be deleted'), findsOneWidget);
    expect(find.text('0 active boxes · in use, cannot be deleted'), findsOneWidget);
    expect(canTap(tester, deleteFor('Coats')), isFalse);
    expect(canTap(tester, deleteFor('Easter Baskets')), isFalse);
    expect(canTap(tester, deleteFor('Spring Decor')), isTrue);
    expect(locksInRows(), findsNothing);
  });

  testWidgets('Turning Master mode on while the page is open unlocks Delete', (tester) async {
    final session = await showScreen(tester, masterMode: false);

    session.masterMode = true;
    await tester.pumpAndSettle();

    expect(canTap(tester, deleteFor('Spring Decor')), isTrue);
  });

  testWidgets('A failed load shows the server\'s sentence and Try again loads it again', (tester) async {
    failLoads = 1;
    await showScreen(tester);

    expect(find.text('The server had a problem. Try again.'), findsOneWidget);
    await tap(tester, find.text('Try again'));

    expect(find.text('Coats'), findsOneWidget);
    expect(find.text('The server had a problem. Try again.'), findsNothing);
  });

  // Adding

  testWidgets('+ adds a category with its emoji and the list reloads', (tester) async {
    await showScreen(tester);

    await tap(tester, find.byTooltip('New category'));
    expect(find.text('New category'), findsWidgets);
    await tester.enterText(find.byType(TextField), '  Halloween  ');
    await tap(tester, find.text('Choose emoji'));
    await tap(tester, find.text('🎃'));
    await tap(tester, find.text('Add category'));

    expect(bodies, [
      {'name': 'Halloween', 'symbol': '🎃'},
    ]);
    expect(requests, ['GET /api/categories', 'POST /api/categories', 'GET /api/categories']);
    expect(find.text('Add category'), findsNothing); // The popup closed
    expect(find.text('Halloween'), findsOneWidget);
    expect(find.text('4 categories'), findsOneWidget);
  });

  testWidgets('A name that is taken keeps the popup open with the server\'s sentence', (tester) async {
    await showScreen(tester);

    await tap(tester, find.byTooltip('New category'));
    await tester.enterText(find.byType(TextField), 'coats');
    await tap(tester, find.text('Add category'));

    expect(find.text(nameTaken), findsOneWidget);
    expect(find.text('Add category'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'coats'), findsOneWidget); // What was typed is kept

    await tester.enterText(find.byType(TextField), 'Coat Racks');
    await tap(tester, find.text('Add category'));
    expect(find.text('Coat Racks'), findsOneWidget);
  });

  testWidgets('A blank name is caught before anything is sent', (tester) async {
    await showScreen(tester);

    await tap(tester, find.byTooltip('New category'));
    await tester.enterText(find.byType(TextField), '   ');
    await tap(tester, find.text('Add category'));

    expect(find.text('Enter a category name.'), findsOneWidget);
    expect(requests, ['GET /api/categories']);
  });

  testWidgets('Cancel closes the popup and sends nothing', (tester) async {
    await showScreen(tester);

    await tap(tester, find.byTooltip('New category'));
    await tester.enterText(find.byType(TextField), 'Halloween');
    await tap(tester, find.text('Cancel'));

    expect(find.text('Add category'), findsNothing);
    expect(requests, ['GET /api/categories']);
  });

  // Editing

  testWidgets('Edit opens the popup filled in, and saving sends the name and the unchanged symbol', (tester) async {
    await showScreen(tester, masterMode: false);

    await tap(tester, editFor('Coats'));
    expect(find.text('Edit category'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Coats'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Winter Coats');
    await tap(tester, find.text('Save changes'));

    expect(requests, ['GET /api/categories', 'PUT /api/categories/1', 'GET /api/categories']);
    expect(bodies, [
      {'name': 'Winter Coats', 'symbol': '🧥'},
    ]);
    expect(find.text('Winter Coats'), findsOneWidget);
  });

  testWidgets('Clear removes the symbol, which is sent as null', (tester) async {
    await showScreen(tester);

    await tap(tester, editFor('Spring Decor'));
    await tap(tester, find.text('Clear'));
    await tap(tester, find.text('Save changes'));

    expect(bodies, [
      {'name': 'Spring Decor', 'symbol': null},
    ]);
    expect(find.text('🌷'), findsNothing);
  });

  testWidgets('Renaming to another category\'s name keeps the popup open with the server\'s sentence',
      (tester) async {
    await showScreen(tester);

    await tap(tester, editFor('Spring Decor'));
    await tester.enterText(find.byType(TextField), 'COATS');
    await tap(tester, find.text('Save changes'));

    expect(find.text(nameTaken), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);
  });

  // Deleting

  testWidgets('Delete asks first, then deletes the category and reloads', (tester) async {
    await showScreen(tester);

    await tap(tester, deleteFor('Spring Decor'));
    expect(find.text('Delete Spring Decor permanently?'), findsOneWidget);
    await tap(tester, find.text('Delete category'));

    expect(requests, ['GET /api/categories', 'DELETE /api/categories/3', 'GET /api/categories']);
    expect(find.text('Spring Decor'), findsNothing);
    expect(find.text('2 categories'), findsOneWidget);
  });

  testWidgets('Cancelling the question deletes nothing', (tester) async {
    await showScreen(tester);

    await tap(tester, deleteFor('Spring Decor'));
    await tap(tester, find.text('Cancel'));

    expect(requests, ['GET /api/categories']);
    expect(find.text('Spring Decor'), findsOneWidget);
  });

  testWidgets('If a box was added since the list loaded, the 409 popup lists the boxes in the way', (tester) async {
    await showScreen(tester);
    deleteReply = reply(
      {
        'error': inUse,
        'details': {
          'boxes': [
            {'id': 6377, 'isDeleted': true},
            {'id': 6744, 'isDeleted': false},
          ],
        },
      },
      409,
    );

    await tap(tester, deleteFor('Spring Decor'));
    await tap(tester, find.text('Delete category'));

    expect(find.text('Spring Decor cannot be deleted'), findsOneWidget);
    expect(find.text(inUse), findsOneWidget);
    expect(find.text('Box #6377'), findsOneWidget);
    expect(find.text('soft-deleted'), findsOneWidget);
    expect(find.text('Box #6744'), findsOneWidget);
    expect(find.text('active'), findsOneWidget);

    await tap(tester, find.text('OK'));
    expect(requests.last, 'GET /api/categories'); // The list reloads after the popup
  });

  testWidgets('A 404 shows the server\'s sentence above the list and reloads', (tester) async {
    await showScreen(tester);
    deleteReply = http.Response('{"error":"This category doesn\'t exist."}', 404);

    await tap(tester, deleteFor('Spring Decor'));
    await tap(tester, find.text('Delete category'));

    expect(find.text("This category doesn't exist."), findsOneWidget);
    expect(requests.last, 'GET /api/categories');
  });

  testWidgets('A 403 (Master mode ran out) shows the sentence and doesn\'t reload', (tester) async {
    await showScreen(tester);
    deleteReply = http.Response('{"error":"Turn on Master mode first."}', 403);

    await tap(tester, deleteFor('Spring Decor'));
    await tap(tester, find.text('Delete category'));

    expect(find.text('Turn on Master mode first.'), findsOneWidget);
    expect(requests.last, 'DELETE /api/categories/3');
  });

  // The model

  test('CategoryListItem reads the counts, and any box at all means in use', () {
    final free = CategoryListItem.fromJson(categories[2]);
    expect(free.name, 'Spring Decor');
    expect(free.symbol, '🌷');
    expect(free.inUse, isFalse);
    expect(CategoryListItem.fromJson(categories[1]).inUse, isTrue); // Only a soft-deleted box
    expect(CategoryListItem.fromJson(categories[0]).activeBoxCount, 12);
  });

  // "+ New category" on New Box

  Future<void> showNewBox(WidgetTester tester, {Future<Category?> Function()? onNewCategory}) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: NewBoxPage(
          categories: const [Category(id: 1, name: 'Coats', symbol: null)],
          buildings: const [Building(id: 2, name: 'Processing Center')],
          onSave: (box) async {},
          onSaveAndPrint: (box) async {},
          onNewCategory: onNewCategory,
        ),
      ),
    );
  }

  testWidgets('On New Box, a category added with "+ New category" is chosen in the dropdown', (tester) async {
    await showNewBox(tester, onNewCategory: () async => const Category(id: 10, name: 'Halloween', symbol: '🎃'));

    await tap(tester, find.text('+ New category'));
    expect(find.text('🎃 Halloween'), findsOneWidget);

    // It joins the list in name order, after Coats
    final dropdown = tester.widget<DropdownButton<int>>(find.byType(DropdownButton<int>).first);
    expect(dropdown.items!.map((i) => i.value), [1, 10]);
    expect(dropdown.value, 10);
  });

  testWidgets('On New Box, cancelling the popup leaves the dropdown as it was', (tester) async {
    await showNewBox(tester, onNewCategory: () async => null);

    await tap(tester, find.text('+ New category'));

    expect(find.text('Choose a category'), findsOneWidget);
  });
}
