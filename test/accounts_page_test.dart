import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imp_app/models/employee_account.dart';
import 'package:imp_app/screens/accounts/accounts_page.dart';
import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/common.dart';

import 'accounts_test_support.dart';
import 'box_test_support.dart';

// The Accounts page on its own (wireframes 10a): what it draws for the data it is given, and which callback each
// button calls. It never talks to the server, so there is no fake server here. AccountsScreen has its own tests.

/// What the buttons called, in order.
class Taps {
  int adds = 0;
  int retries = 0;
  final List<int> edits = [];
  final List<int> deactivates = [];
  final List<int> reactivates = [];
}

void main() {
  // The page has no Scaffold of its own, so the test gives it one
  Future<Taps> showPage(
    WidgetTester tester, {
    List<EmployeeAccount>? employees,
    bool noList = false,
    bool loading = false,
    String? error,
    String? actionError,
    bool masterMode = true,
    int? currentEmployeeId = 1,
    Size size = const Size(1400, 2600),
  }) async {
    useScreen(tester, size);
    final taps = Taps();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          body: AccountsPage(
            employees: noList ? null : (employees ?? sampleEmployees()),
            loading: loading,
            error: error,
            actionError: actionError,
            masterMode: masterMode,
            currentEmployeeId: currentEmployeeId,
            onAdd: () => taps.adds++,
            onEdit: (e) => taps.edits.add(e.id),
            onDeactivate: (e) => taps.deactivates.add(e.id),
            onReactivate: (e) => taps.reactivates.add(e.id),
            onRetry: () => taps.retries++,
          ),
        ),
      ),
    );
    await tester.pump();
    return taps;
  }

  Finder row(String name) => find.widgetWithText(AccountRow, name);
  Finder rowButton(String name, String label) =>
      find.descendant(of: row(name), matching: find.widgetWithText(OutlinedButton, label));
  Finder rowText(String name, String text) => find.descendant(of: row(name), matching: find.text(text));
  bool enabled(WidgetTester tester, Finder button) => tester.widget<OutlinedButton>(button).onPressed != null;

  group('header', () {
    testWidgets('shows the title and the Master only line', (tester) async {
      await showPage(tester);

      expect(find.text('Account Management'), findsOneWidget);
      expect(
        find.text('Master only. Manage employee accounts, the alert threshold, and idle sign-out.'),
        findsOneWidget,
      );
    });

    testWidgets('the + button calls onAdd', (tester) async {
      final taps = await showPage(tester);

      await tester.tap(find.byTooltip('Add employee'));
      await tester.pump();

      expect(taps.adds, 1);
    });

    testWidgets('the + button is there even while the first load is out', (tester) async {
      await showPage(tester, noList: true, loading: true);

      expect(find.byTooltip('Add employee'), findsOneWidget);
    });
  });

  group('settings cards', () {
    testWidgets('show 180 days and 10 minutes as fixed text', (tester) async {
      await showPage(tester);

      expect(find.text('Alert threshold'), findsOneWidget);
      expect(find.text('180 days'), findsOneWidget);
      expect(find.text('Idle sign-out'), findsOneWidget);
      expect(find.text('10 minutes'), findsOneWidget);
    });

    testWidgets('explain each setting, including that the numbers are placeholders', (tester) async {
      await showPage(tester);

      expect(find.textContaining('before it raises a storage alert'), findsOneWidget);
      expect(find.textContaining('180 is a placeholder until Thrift on Purpose chooses the number'), findsOneWidget);
      expect(find.textContaining('returns to the PIN screen'), findsOneWidget);
      expect(find.textContaining('10 is a placeholder'), findsOneWidget);
    });

    testWidgets('both Change buttons are drawn, and neither does anything yet', (tester) async {
      final taps = await showPage(tester);

      final changes = find.widgetWithText(OutlinedButton, 'Change');
      expect(changes, findsNWidgets(2));
      for (var i = 0; i < 2; i++) {
        expect(tester.widget<OutlinedButton>(changes.at(i)).onPressed, isNull);
      }

      await tester.tap(changes.first, warnIfMissed: false);
      await tester.pump();
      expect(taps.adds + taps.edits.length + taps.deactivates.length + taps.reactivates.length, 0);
    });

    testWidgets('come before the note and the employees', (tester) async {
      await showPage(tester);

      final alertY = tester.getTopLeft(find.text('Alert threshold')).dy;
      final idleY = tester.getTopLeft(find.text('Idle sign-out')).dy;
      final noteY = tester.getTopLeft(find.textContaining('Every employee account has the same access')).dy;
      final firstRowY = tester.getTopLeft(row('Dipper')).dy;
      expect(alertY, lessThan(idleY));
      expect(idleY, lessThan(noteY));
      expect(noteY, lessThan(firstRowY));
    });
  });

  group('note', () {
    testWidgets('says every account has the same access, and that accounts are deactivated, not deleted', (tester) async {
      await showPage(tester);

      expect(
        find.text(
          'Every employee account has the same access. Accounts are deactivated, not deleted. Edit changes the name or PIN.',
        ),
        findsOneWidget,
      );
    });
  });

  group('rows', () {
    testWidgets('one row per employee, in the order given', (tester) async {
      await showPage(tester);

      expect(find.byType(AccountRow), findsNWidgets(5));
      final ys = ['Dipper', 'Mabel', 'Stan', 'Soos', 'Wendy'].map((n) => tester.getTopLeft(row(n)).dy).toList();
      expect([...ys]..sort(), ys);
    });

    testWidgets('each row shows the employee\'s name and initial', (tester) async {
      await showPage(tester);

      expect(find.descendant(of: row('Mabel'), matching: find.byType(Avatar)), findsOneWidget);
      expect(rowText('Mabel', 'M'), findsOneWidget);
      expect(rowText('Dipper', 'D'), findsOneWidget);
      expect(rowText('Wendy', 'W'), findsOneWidget);
    });

    testWidgets('an activated employee shows Activated and the last sign-in date as MM/DD/YY', (tester) async {
      await showPage(tester);

      expect(rowText('Mabel', 'Activated · Last sign-in 10/07/26'), findsOneWidget);
      expect(rowText('Stan', 'Activated · Last sign-in 10/06/26'), findsOneWidget);
    });

    testWidgets('a deactivated employee shows Deactivated and the last sign-in date', (tester) async {
      await showPage(tester);

      expect(rowText('Soos', 'Deactivated · Last sign-in 09/25/26'), findsOneWidget);
    });

    testWidgets('an employee who never signed in says so', (tester) async {
      await showPage(tester);

      expect(rowText('Wendy', 'Activated · Never signed in'), findsOneWidget);
    });

    testWidgets('a deactivated employee who never signed in', (tester) async {
      await showPage(tester, employees: [
        const EmployeeAccount(id: 9, name: 'Ghost', isActivated: false, lastSignInAt: null),
      ]);

      expect(rowText('Ghost', 'Deactivated · Never signed in'), findsOneWidget);
    });

    testWidgets('the date is shown in the tablet\'s time zone', (tester) async {
      final signedIn = DateTime.utc(2026, 3, 9, 4, 30);
      final local = signedIn.toLocal();
      String two(int n) => n.toString().padLeft(2, '0');
      final expected = '${two(local.month)}/${two(local.day)}/${two(local.year % 100)}';
      await showPage(tester, employees: [
        EmployeeAccount(id: 9, name: 'Zone', isActivated: true, lastSignInAt: signedIn),
      ]);

      expect(rowText('Zone', 'Activated · Last sign-in $expected'), findsOneWidget);
    });

    testWidgets('the dot is black for activated and light gray for deactivated', (tester) async {
      await showPage(tester);

      Color? dotColor(String name) {
        final dot = find.descendant(
          of: row(name),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 14 &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).shape == BoxShape.circle,
          ),
        );
        expect(dot, findsOneWidget);
        return (tester.widget<Container>(dot).decoration as BoxDecoration).color;
      }

      expect(dotColor('Mabel'), AppColors.ink);
      expect(dotColor('Soos'), const Color(0xFFC8C8C8));
    });

    testWidgets('an activated employee has Edit and Deactivate, and no Reactivate', (tester) async {
      await showPage(tester);

      expect(rowButton('Mabel', 'Edit'), findsOneWidget);
      expect(rowButton('Mabel', 'Deactivate'), findsOneWidget);
      expect(rowButton('Mabel', 'Reactivate'), findsNothing);
    });

    testWidgets('a deactivated employee has Edit and Reactivate, and no Deactivate', (tester) async {
      await showPage(tester);

      expect(rowButton('Soos', 'Edit'), findsOneWidget);
      expect(rowButton('Soos', 'Reactivate'), findsOneWidget);
      expect(rowButton('Soos', 'Deactivate'), findsNothing);
    });

    testWidgets('a long name is cut short instead of overflowing', (tester) async {
      await showPage(tester, employees: [
        EmployeeAccount(
          id: 9,
          name: 'A very long employee name ' * 8,
          isActivated: true,
          lastSignInAt: DateTime.utc(2026, 10, 7, 12),
        ),
      ]);

      expect(tester.takeException(), isNull);
      expect(find.byType(AccountRow), findsOneWidget);
    });

    testWidgets('an empty list says there are no employees, and keeps the settings and note', (tester) async {
      await showPage(tester, employees: const []);

      expect(find.text('No employees yet. Tap + to add one.'), findsOneWidget);
      expect(find.byType(AccountRow), findsNothing);
      expect(find.text('180 days'), findsOneWidget);
    });

    testWidgets('an empty list that is still loading does not say there are none', (tester) async {
      await showPage(tester, employees: const [], loading: true);

      expect(find.text('No employees yet. Tap + to add one.'), findsNothing);
    });
  });

  group('buttons call back with the right employee', () {
    testWidgets('Edit', (tester) async {
      final taps = await showPage(tester);

      await tester.tap(rowButton('Stan', 'Edit'));
      await tester.pump();

      expect(taps.edits, [3]);
      expect(taps.deactivates, isEmpty);
      expect(taps.reactivates, isEmpty);
    });

    testWidgets('Deactivate', (tester) async {
      final taps = await showPage(tester);

      await tester.tap(rowButton('Mabel', 'Deactivate'));
      await tester.pump();

      expect(taps.deactivates, [2]);
      expect(taps.edits, isEmpty);
      expect(taps.reactivates, isEmpty);
    });

    testWidgets('Reactivate', (tester) async {
      final taps = await showPage(tester);

      await tester.tap(rowButton('Soos', 'Reactivate'));
      await tester.pump();

      expect(taps.reactivates, [4]);
      expect(taps.edits, isEmpty);
      expect(taps.deactivates, isEmpty);
    });

    testWidgets('each tap is one call, and rows do not mix up', (tester) async {
      final taps = await showPage(tester);

      await tester.tap(rowButton('Wendy', 'Edit'));
      await tester.tap(rowButton('Mabel', 'Edit'));
      await tester.tap(rowButton('Stan', 'Deactivate'));
      await tester.pump();

      expect(taps.edits, [5, 2]);
      expect(taps.deactivates, [3]);
    });
  });

  group('the signed-in employee', () {
    testWidgets('their Deactivate is inactive, and the row says why', (tester) async {
      await showPage(tester);

      expect(enabled(tester, rowButton('Dipper', 'Deactivate')), isFalse);
      expect(rowText('Dipper', "You're signed in with this account"), findsOneWidget);
      expect(
        find.descendant(
          of: row('Dipper'),
          matching: find.byTooltip("You can't deactivate the account you're signed in with"),
        ),
        findsOneWidget,
      );
    });

    testWidgets('tapping their Deactivate does nothing', (tester) async {
      final taps = await showPage(tester);

      await tester.tap(rowButton('Dipper', 'Deactivate'), warnIfMissed: false);
      await tester.pump();

      expect(taps.deactivates, isEmpty);
    });

    testWidgets('their Edit still works, since they can change their own name or PIN', (tester) async {
      final taps = await showPage(tester);

      expect(enabled(tester, rowButton('Dipper', 'Edit')), isTrue);
      await tester.tap(rowButton('Dipper', 'Edit'));
      await tester.pump();

      expect(taps.edits, [1]);
    });

    testWidgets('everyone else\'s Deactivate is active, and only their row has the note', (tester) async {
      await showPage(tester);

      for (final name in ['Mabel', 'Stan', 'Wendy']) {
        expect(enabled(tester, rowButton(name, 'Deactivate')), isTrue, reason: name);
        expect(rowText(name, "You're signed in with this account"), findsNothing, reason: name);
      }
      expect(find.text("You're signed in with this account"), findsOneWidget);
    });

    testWidgets('with no signed-in employee given, every Deactivate is active', (tester) async {
      await showPage(tester, currentEmployeeId: null);

      for (final name in ['Dipper', 'Mabel', 'Stan', 'Wendy']) {
        expect(enabled(tester, rowButton(name, 'Deactivate')), isTrue, reason: name);
      }
      expect(find.text("You're signed in with this account"), findsNothing);
    });
  });

  group('loading and errors', () {
    testWidgets('a thin bar shows while a request is out, and the rows stay', (tester) async {
      await showPage(tester, loading: true);

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byType(AccountRow), findsNWidgets(5));
    });

    testWidgets('no bar when nothing is loading', (tester) async {
      await showPage(tester);

      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('before the first answer there is nothing to show but the bar', (tester) async {
      await showPage(tester, noList: true, loading: true);

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byType(AccountRow), findsNothing);
      expect(find.byType(ErrorBox), findsNothing);
      expect(find.text('Try again'), findsNothing);
      expect(find.text('180 days'), findsNothing);
    });

    testWidgets('a first load that failed shows the sentence and Try again', (tester) async {
      final taps = await showPage(tester, noList: true, error: 'The employees could not be read.');

      expect(find.byType(ErrorBox), findsOneWidget);
      expect(find.text('The employees could not be read.'), findsOneWidget);
      expect(find.byType(AccountRow), findsNothing);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(taps.retries, 1);
    });

    testWidgets('a failed first load with no sentence (ApiClient opened another screen) still offers Try again', (tester) async {
      await showPage(tester, noList: true);

      expect(find.byType(ErrorBox), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('a reload that failed keeps the old rows and shows the sentence above them', (tester) async {
      final taps = await showPage(tester, error: "Can't reach the server. Check the connection and try again.");

      expect(find.text("Can't reach the server. Check the connection and try again."), findsOneWidget);
      expect(find.byType(AccountRow), findsNWidgets(5));

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(taps.retries, 1);
    });

    testWidgets('an action error shows above the list, with no Try again', (tester) async {
      await showPage(tester, actionError: ownAccountSentence);

      expect(find.text(ownAccountSentence), findsOneWidget);
      expect(find.byType(AccountRow), findsNWidgets(5));
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('a load error and an action error can show together', (tester) async {
      await showPage(tester, error: 'Load failed.', actionError: 'Action failed.');

      expect(find.text('Load failed.'), findsOneWidget);
      expect(find.text('Action failed.'), findsOneWidget);
    });

    testWidgets('no error boxes when all is well', (tester) async {
      await showPage(tester);

      expect(find.byType(ErrorBox), findsNothing);
    });
  });

  group('Master mode off', () {
    testWidgets('shows only the message, with no settings and no employees', (tester) async {
      await showPage(tester, masterMode: false);

      expect(
        find.text('Master mode is off. Turn it on with the Master tag in the sidebar to manage accounts.'),
        findsOneWidget,
      );
      expect(find.byType(AccountRow), findsNothing);
      expect(find.text('180 days'), findsNothing);
      expect(find.text('Alert threshold'), findsNothing);
      expect(find.textContaining('Every employee account has the same access'), findsNothing);
    });

    testWidgets('keeps the title, and the + button is inactive', (tester) async {
      final taps = await showPage(tester, masterMode: false);

      expect(find.text('Account Management'), findsOneWidget);
      expect(tester.widget<IconButton>(find.byType(IconButton)).onPressed, isNull);

      await tester.tap(find.byTooltip('Add employee'), warnIfMissed: false);
      await tester.pump();
      expect(taps.adds, 0);
    });

    testWidgets('an old error is not shown, since the message is the whole story', (tester) async {
      await showPage(tester, masterMode: false, error: masterModeSentence, actionError: masterModeSentence);

      expect(find.text(masterModeSentence), findsNothing);
      expect(find.byType(ErrorBox), findsNothing);
    });

    testWidgets('with Master mode on again, the list is back', (tester) async {
      await showPage(tester, masterMode: true);

      expect(find.byType(AccountRow), findsNWidgets(5));
      expect(find.textContaining('Master mode is off'), findsNothing);
    });
  });

  group('narrow screens', () {
    testWidgets('the buttons move under the name, and nothing overflows', (tester) async {
      await showPage(tester, size: const Size(400, 2600));

      expect(tester.takeException(), isNull);
      final nameY = tester.getTopLeft(find.descendant(of: row('Mabel'), matching: find.text('Mabel'))).dy;
      final editY = tester.getTopLeft(rowButton('Mabel', 'Edit')).dy;
      expect(editY, greaterThan(nameY));
      expect(rowButton('Mabel', 'Deactivate'), findsOneWidget);
    });

    testWidgets('the buttons still call back', (tester) async {
      final taps = await showPage(tester, size: const Size(400, 2600));

      await tester.tap(rowButton('Mabel', 'Edit'));
      await tester.tap(rowButton('Soos', 'Reactivate'));
      await tester.pump();

      expect(taps.edits, [2]);
      expect(taps.reactivates, [4]);
    });

    testWidgets('on a wide screen the buttons sit beside the name', (tester) async {
      await showPage(tester);

      final nameY = tester.getTopLeft(find.descendant(of: row('Mabel'), matching: find.text('Mabel'))).dy;
      final editY = tester.getTopLeft(rowButton('Mabel', 'Edit')).dy;
      expect((editY - nameY).abs(), lessThan(60));
    });

    testWidgets('the settings cards fit too', (tester) async {
      await showPage(tester, size: const Size(400, 2600));

      expect(tester.takeException(), isNull);
      expect(find.text('180 days'), findsOneWidget);
    });
  });
}
