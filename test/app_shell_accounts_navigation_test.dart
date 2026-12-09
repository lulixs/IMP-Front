import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imp_app/appearance.dart';
import 'package:imp_app/models/preferences.dart';
import 'package:imp_app/screens/accounts/accounts_page.dart';
import 'package:imp_app/screens/dashboard/dashboard_page.dart';
import 'package:imp_app/screens/devices/devices_page.dart';
import 'package:imp_app/screens/login/master_login_page.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/press_fill.dart';

import 'accounts_test_support.dart';
import 'box_test_support.dart';

// The Accounts item in the sidebar. It is Master only: locked while Master mode is off (tapping it offers to turn
// Master mode on), and it opens the Accounts page while Master mode is on.

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<FakeAccountsServer> showDashboard(
    WidgetTester tester, {
    bool master = true,
    Size size = const Size(1400, 2600),
    Session? session,
  }) async {
    useScreen(tester, size);
    final s = FakeAccountsServer();
    await tester.pumpWidget(s.app(DashboardPage(api: s.api, session: session ?? s.session(master: master))));
    await tester.pumpAndSettle();
    return s;
  }

  Finder item(String label) => find.widgetWithText(PressFill, label);

  bool highlighted(WidgetTester tester, String label) {
    // The selected item is filled with navOn. Its text color can't tell, since in Rift every item's text is cream.
    final fill = find.ancestor(of: item(label), matching: find.byType(Material)).first;
    return tester.widget<Material>(fill).color == AppColors.navOn;
  }

  bool canPop(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first).canPop();

  group('Master mode on', () {
    testWidgets('Accounts opens the Accounts page and loads the employees', (tester) async {
      final s = await showDashboard(tester);

      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();

      expect(find.byType(AccountsPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
      expect(s.count('GET', '/api/employees'), 1);
      expect(find.byType(AccountRow), findsNWidgets(5));
    });

    testWidgets('moves the highlight to Accounts', (tester) async {
      await showDashboard(tester);
      expect(highlighted(tester, 'Dashboard'), isTrue);

      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();

      expect(highlighted(tester, 'Accounts'), isTrue);
      expect(highlighted(tester, 'Dashboard'), isFalse);
    });

    testWidgets('replaces the page, so the stack does not grow', (tester) async {
      await showDashboard(tester);

      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();

      expect(canPop(tester), isFalse);
    });

    testWidgets('tapping Accounts again does not reload', (tester) async {
      final s = await showDashboard(tester);
      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();

      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();

      expect(s.count('GET', '/api/employees'), 1);
      expect(find.byType(AccountRow), findsNWidgets(5));
    });

    testWidgets('Dashboard and Boxes still work from the Accounts page', (tester) async {
      final s = await showDashboard(tester);
      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();

      await tester.tap(item('Dashboard'));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.byType(AccountsPage), findsNothing);
      expect(highlighted(tester, 'Dashboard'), isTrue);
      expect(s.count('GET', '/api/dashboard'), 2);
    });

    testWidgets('Accounts can be opened again after leaving it, and loads fresh', (tester) async {
      final s = await showDashboard(tester);
      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();
      await tester.tap(item('Dashboard'));
      await tester.pumpAndSettle();

      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();

      expect(s.count('GET', '/api/employees'), 2);
    });

    testWidgets('Devices opens the Devices page and loads the tablets', (tester) async {
      final s = await showDashboard(tester);

      await tester.tap(item('Devices'));
      await tester.pumpAndSettle();

      expect(find.byType(DevicesPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
      expect(highlighted(tester, 'Devices'), isTrue);
      expect(s.count('GET', '/api/devices'), 1);
      expect(find.byType(DeviceCard), findsOneWidget);
    });

    testWidgets('Accounts and Audit Log have an action', (tester) async {
      await showDashboard(tester);

      for (final label in ['Accounts', 'Audit Log']) {
        expect(tester.widget<PressFill>(item(label)).onTap, isNotNull, reason: label);
      }
    });
  });

  group('Master mode off', () {
    testWidgets('tapping Accounts offers to turn Master mode on, and opens nothing', (tester) async {
      final s = await showDashboard(tester, master: false);

      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();

      expect(find.text('Turn on Master mode?'), findsOneWidget);
      expect(find.byType(AccountsPage), findsNothing);
      expect(s.count('GET', '/api/employees'), 0);
    });

    testWidgets('Cancel on that popup leaves the dashboard as it was', (tester) async {
      final s = await showDashboard(tester, master: false);
      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.byType(AccountsPage), findsNothing);
      expect(s.count('GET', '/api/employees'), 0);
    });

    Future<void> openMasterSignIn(WidgetTester tester) async {
      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Turn on'));
      await tester.pumpAndSettle();
      expect(find.byType(MasterLoginPage), findsOneWidget);
    }

    testWidgets('signing in with the Master account opens the Accounts page, with no second tap', (tester) async {
      final s = await showDashboard(tester, master: false);
      final session = tester.widget<DashboardPage>(find.byType(DashboardPage)).session;
      await openMasterSignIn(tester);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'store@example.org');
      await tester.enterText(fields.at(1), 'master123');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pumpAndSettle();

      expect(session.masterMode, isTrue);
      expect(find.byType(MasterLoginPage), findsNothing);
      expect(find.byType(AccountsPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
      expect(highlighted(tester, 'Accounts'), isTrue);
      expect(canPop(tester), isFalse);
      expect(s.count('GET', '/api/employees'), 1);
    });

    testWidgets('Cancel on the Master sign-in stays on the dashboard', (tester) async {
      final s = await showDashboard(tester, master: false);
      await openMasterSignIn(tester);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.byType(AccountsPage), findsNothing);
      expect(s.count('GET', '/api/employees'), 0);
    });

    testWidgets("the Master sign-in is the dark version of the employee's theme, until it closes", (tester) async {
      addTearDown(appearance.reset);
      for (final theme in AppTheme.values) {
        appearance.apply(Preferences(theme: theme, boxNumberFormat: BoxNumberFormat.short));
        await showDashboard(tester, master: false);
        await openMasterSignIn(tester);

        final page = find.descendant(of: find.byType(MasterLoginPage), matching: find.byType(Scaffold));
        expect(tester.widget<Scaffold>(page).backgroundColor, theme.dark.page, reason: theme.label);
        expect(AppColors.logo.outline, theme.palette.logo.outline, reason: 'the same five colors');

        await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
        await tester.pumpAndSettle();
        expect(AppColors.page, theme.palette.page, reason: theme.label);
      }
    });
  });

  group('Master mode turned off while on the page', () {
    testWidgets('the page shows the Master mode message, and Accounts in the sidebar stays highlighted', (tester) async {
      final s = FakeAccountsServer();
      final session = s.session();
      await showDashboard(tester, session: session);
      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();

      session.masterMode = false;
      await tester.pumpAndSettle();

      expect(find.textContaining('Master mode is off'), findsOneWidget);
      expect(find.byType(AccountRow), findsNothing);
      expect(highlighted(tester, 'Accounts'), isTrue);
    });
  });

  group('narrow screens, where the sidebar is a drawer', () {
    const narrow = Size(639, 1400);

    testWidgets('Accounts closes the drawer and opens the page', (tester) async {
      await showDashboard(tester, size: narrow);
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsOneWidget);

      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();

      expect(find.byType(Drawer), findsNothing);
      expect(find.byType(AccountsPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
      expect(canPop(tester), isFalse);
    });

    testWidgets('on the Accounts page, its own item just closes the drawer', (tester) async {
      final s = await showDashboard(tester, size: narrow);
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();

      await tester.tap(item('Accounts'));
      await tester.pumpAndSettle();

      expect(find.byType(Drawer), findsNothing);
      expect(find.byType(AccountsPage), findsOneWidget);
      expect(s.count('GET', '/api/employees'), 1);
    });
  });
}
