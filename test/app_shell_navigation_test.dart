import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imp_app/screens/boxes/boxes_page.dart';
import 'package:imp_app/screens/categories/categories_page.dart';
import 'package:imp_app/screens/dashboard/category_card.dart';
import 'package:imp_app/screens/dashboard/dashboard_page.dart';
import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/press_fill.dart';

import 'box_test_support.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<FakeServer> showDashboard(WidgetTester tester, {Size size = const Size(1400, 1200)}) async {
    useScreen(tester, size);
    final s = FakeServer();
    await tester.pumpWidget(s.app(DashboardPage(api: s.api, session: s.session())));
    await tester.pumpAndSettle();
    return s;
  }

  // The sidebar item or bottom button with this label
  Finder item(String label) => find.widgetWithText(PressFill, label);

  // Is the sidebar item drawn as the current page (in the selected item's colors)?
  bool highlighted(WidgetTester tester, String label) {
    // The selected item is filled with navOn. Its text color can't tell, since in Rift every item's text is cream.
    final fill = find.ancestor(of: item(label), matching: find.byType(Material)).first;
    return tester.widget<Material>(fill).color == AppColors.navOn;
  }

  bool canPop(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first).canPop();

  group('sidebar', () {
    testWidgets('highlights the current page', (tester) async {
      await showDashboard(tester);
      expect(highlighted(tester, 'Dashboard'), isTrue);
      expect(highlighted(tester, 'Boxes'), isFalse);
    });

    testWidgets('Boxes opens the Boxes list and moves the highlight', (tester) async {
      final s = await showDashboard(tester);

      await tester.tap(item('Boxes'));
      await tester.pumpAndSettle();

      expect(find.byType(BoxesPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
      expect(s.boxListGets.length, 1);
      expect(highlighted(tester, 'Boxes'), isTrue);
      expect(highlighted(tester, 'Dashboard'), isFalse);
    });

    testWidgets('Dashboard opens the dashboard again', (tester) async {
      final s = await showDashboard(tester);
      await tester.tap(item('Boxes'));
      await tester.pumpAndSettle();

      await tester.tap(item('Dashboard'));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.byType(CategoryCard), findsOneWidget);
      expect(find.byType(BoxesPage), findsNothing);
      expect(s.count('GET', '/api/dashboard'), 2);
      expect(highlighted(tester, 'Dashboard'), isTrue);
    });

    testWidgets('switching pages replaces the page, so the stack does not grow', (tester) async {
      await showDashboard(tester);
      await tester.tap(item('Boxes'));
      await tester.pumpAndSettle();
      expect(canPop(tester), isFalse);

      await tester.tap(item('Dashboard'));
      await tester.pumpAndSettle();
      expect(canPop(tester), isFalse);
    });

    testWidgets('tapping the current page\'s item does nothing', (tester) async {
      final s = await showDashboard(tester);
      await tester.tap(item('Dashboard'));
      await tester.pumpAndSettle();
      expect(s.count('GET', '/api/dashboard'), 1);
      expect(find.byType(DashboardPage), findsOneWidget);

      await tester.tap(item('Boxes'));
      await tester.pumpAndSettle();
      await tester.tap(item('Boxes'));
      await tester.pumpAndSettle();
      expect(s.boxListGets.length, 1);
    });

    testWidgets('Categories opens the Categories page and moves the highlight', (tester) async {
      useScreen(tester);
      final s = FakeServer()
        ..onCategories = (_) async => ok({
          'categories': [
            {'id': 1, 'name': 'Coats', 'symbol': null, 'activeBoxCount': 2, 'deletedBoxCount': 0},
          ],
        });
      await tester.pumpWidget(s.app(DashboardPage(api: s.api, session: s.session())));
      await tester.pumpAndSettle();

      await tester.tap(item('Categories'));
      await tester.pumpAndSettle();

      expect(find.byType(CategoriesPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
      expect(s.count('GET', '/api/categories'), 1);
      expect(highlighted(tester, 'Categories'), isTrue);
      expect(highlighted(tester, 'Dashboard'), isFalse);
      expect(canPop(tester), isFalse);
    });
  });

  group('bottom bar', () {
    testWidgets('Scan, Search, and Alerts have actions', (tester) async {
      await showDashboard(tester);
      expect(tester.widget<PressFill>(item('Scan')).onTap, isNotNull);
      expect(tester.widget<PressFill>(item('Search')).onTap, isNotNull);
      expect(tester.widget<PressFill>(item('Alerts')).onTap, isNotNull);
    });

    testWidgets('Search opens Boxes with the search field ready to type in', (tester) async {
      await showDashboard(tester);

      await tester.tap(item('Search'));
      await tester.pumpAndSettle();

      expect(find.byType(BoxesPage), findsOneWidget);
      expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
      expect(highlighted(tester, 'Boxes'), isTrue);
      expect(canPop(tester), isFalse);
    });

    testWidgets('opening Boxes from the sidebar does not focus the search field', (tester) async {
      await showDashboard(tester);
      await tester.tap(item('Boxes'));
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isFalse);
    });

    testWidgets('Search on the Boxes page starts a fresh list with the field focused', (tester) async {
      final s = await showDashboard(tester);
      await tester.tap(item('Boxes'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'coat');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(s.boxListGets.last.queryParameters['search'], 'coat');

      await tester.tap(item('Search'));
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
      expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
      expect(canPop(tester), isFalse);
    });
  });

  group('Back from a box', () {
    testWidgets('returns to the Boxes list, not to the dashboard', (tester) async {
      await showDashboard(tester);
      await tester.tap(item('Boxes'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Box #6789'));
      await pumpFor(tester);
      expect(find.text('Save changes'), findsOneWidget);
      expect(canPop(tester), isTrue);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await pumpFor(tester);

      expect(find.byType(BoxesPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
      expect(canPop(tester), isFalse);
    });
  });

  group('narrow screens, where the sidebar is a drawer', () {
    const narrow = Size(639, 1000);

    testWidgets('Boxes closes the drawer and opens the list in place of the dashboard', (tester) async {
      await showDashboard(tester, size: narrow);
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsOneWidget);

      await tester.tap(item('Boxes'));
      await tester.pumpAndSettle();

      expect(find.byType(Drawer), findsNothing);
      expect(find.byType(BoxesPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
      expect(canPop(tester), isFalse);
    });

    testWidgets('the current page\'s item just closes the drawer', (tester) async {
      final s = await showDashboard(tester, size: narrow);
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();

      await tester.tap(item('Dashboard'));
      await tester.pumpAndSettle();

      expect(find.byType(Drawer), findsNothing);
      expect(find.byType(DashboardPage), findsOneWidget);
      expect(s.count('GET', '/api/dashboard'), 1);
      expect(canPop(tester), isFalse);
    });

    testWidgets('Search still opens Boxes with the field ready', (tester) async {
      await showDashboard(tester, size: narrow);
      await tester.tap(item('Search'));
      await tester.pumpAndSettle();

      expect(find.byType(BoxesPage), findsOneWidget);
      expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
    });
  });
}
