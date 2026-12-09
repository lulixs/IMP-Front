import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:imp_app/screens/accounts/accounts_page.dart';
import 'package:imp_app/screens/accounts/accounts_screen.dart';
import 'package:imp_app/session.dart';
import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/common.dart';
import 'package:imp_app/widgets/press_fill.dart';

import 'accounts_test_support.dart';
import 'box_test_support.dart';

// The Accounts page connected to a fake server (IMP-Back docs/api/accounts.md): what it asks for, what it does
// with the answers, and how Add, Edit, Deactivate and Reactivate change the list. The page's looks are in
// accounts_page_test, and the popup's rules in employee_dialog_test.

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<void> show(WidgetTester tester, FakeAccountsServer s, Session session) async {
    useScreen(tester, const Size(1400, 2600));
    await tester.pumpWidget(s.app(AccountsScreen(api: s.api, session: session)));
    await tester.pumpAndSettle();
  }

  // The sidebar also has the signed-in name, so look inside the page only
  Finder inPage(Finder f) => find.descendant(of: find.byType(AccountsPage), matching: f);
  Finder row(String name) => find.widgetWithText(AccountRow, name);
  Finder rowButton(String name, String label) =>
      find.descendant(of: row(name), matching: find.widgetWithText(OutlinedButton, label));
  Finder rowText(String name, String text) => find.descendant(of: row(name), matching: find.text(text));
  Finder inDialog(Finder f) => find.descendant(of: find.byType(Dialog), matching: f);
  Finder dialogField(int i) => inDialog(find.byType(TextField)).at(i);
  Finder dialogButton(String label) => inDialog(find.widgetWithText(FilledButton, label));
  Finder dialogCancel() => inDialog(find.widgetWithText(OutlinedButton, 'Cancel'));
  Finder errorBox(String message) => find.descendant(of: find.byType(ErrorBox), matching: find.text(message));
  Finder wheel() => find.byType(CircularProgressIndicator);
  Finder barrier() => find.byWidgetPredicate((w) => w is ModalBarrier && w.color == AppColors.overlay);

  // Deactivate and Reactivate ask a yes or no question first. This taps the button, then Yes.
  Future<void> tapAndConfirm(WidgetTester tester, Finder button) async {
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(dialogButton('Yes'));
  }

  Future<void> fillDialog(WidgetTester tester, {String? name, String? pin, String? confirm}) async {
    if (name != null) await tester.enterText(dialogField(0), name);
    if (pin != null) await tester.enterText(dialogField(1), pin);
    if (confirm != null) await tester.enterText(dialogField(2), confirm);
    await tester.pump();
  }

  Future<void> openAdd(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Add employee'));
    await tester.pumpAndSettle();
  }

  Future<void> openEdit(WidgetTester tester, String name) async {
    await tester.tap(rowButton(name, 'Edit'));
    await tester.pumpAndSettle();
  }

  group('loading the list', () {
    testWidgets('asks for GET /api/employees once, and shows every employee', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      expect(s.count('GET', '/api/employees'), 1);
      expect(find.byType(AccountRow), findsNWidgets(5));
      for (final name in ['Dipper', 'Mabel', 'Stan', 'Soos', 'Wendy']) {
        expect(row(name), findsOneWidget, reason: name);
      }
      expect(rowText('Soos', 'Deactivated'), findsOneWidget);
      expect(rowText('Soos', 'Last sign-in 09/25/26'), findsOneWidget);
      expect(rowText('Wendy', 'Activated'), findsOneWidget);
      expect(rowText('Wendy', 'Never signed in'), findsOneWidget);
    });

    testWidgets('asks for nothing but the employees', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      expect(s.requests.length, 1);
    });

    testWidgets('shows the loading bar until the answer comes, and no rows before it', (tester) async {
      final s = FakeAccountsServer();
      final pending = Completer<http.Response>();
      s.onList = (_) => pending.future;
      useScreen(tester, const Size(1400, 2600));
      await tester.pumpWidget(s.app(AccountsScreen(api: s.api, session: s.session())));
      await tester.pump();

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byType(AccountRow), findsNothing);

      pending.complete(ok({'employees': s.employees}));
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(AccountRow), findsNWidgets(5));
    });

    testWidgets('highlights Accounts in the sidebar', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      // The selected item is filled with navOn (its text color can't tell in Rift, where every item's text is cream)
      final fill = find.ancestor(of: find.widgetWithText(PressFill, 'Accounts'), matching: find.byType(Material)).first;
      expect(tester.widget<Material>(fill).color, AppColors.navOn);
    });

    testWidgets('an empty store shows the empty message', (tester) async {
      final s = FakeAccountsServer(employees: []);
      await show(tester, s, s.session());

      expect(find.text('No employees yet. Tap + to add one.'), findsOneWidget);
    });
  });

  group('when loading fails', () {
    testWidgets('the server\'s sentence shows with Try again, and Try again loads the list', (tester) async {
      final s = FakeAccountsServer();
      var fail = true;
      s.onList = (_) async => fail ? errorReply(403, masterModeSentence) : ok({'employees': s.employees});
      await show(tester, s, s.session());

      expect(errorBox(masterModeSentence), findsOneWidget);
      expect(find.byType(AccountRow), findsNothing);

      fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(s.count('GET', '/api/employees'), 2);
      expect(find.byType(ErrorBox), findsNothing);
      expect(find.byType(AccountRow), findsNWidgets(5));
    });

    testWidgets('a lost connection says so', (tester) async {
      final s = FakeAccountsServer();
      s.onList = (_) async => throw http.ClientException('no route');
      await show(tester, s, s.session());

      expect(errorBox("Can't reach the server. Check the connection and try again."), findsOneWidget);
    });

    testWidgets('a server error shows its generic sentence', (tester) async {
      final s = FakeAccountsServer();
      s.onList = (_) async => http.Response('', 500);
      await show(tester, s, s.session());

      expect(errorBox('There is an issue with the server (error 500).'), findsOneWidget);
    });

    testWidgets('a code means ApiClient opened another screen, so no sentence shows', (tester) async {
      final s = FakeAccountsServer();
      s.onList = (_) async => errorReply(401, "You've been signed out. Sign in again.", code: 'sessionEnded');
      await show(tester, s, s.session());

      expect(find.byType(ErrorBox), findsNothing);
      expect(find.text("You've been signed out. Sign in again."), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('a reply the app can\'t read says so, and stops the loading bar', (tester) async {
      await withoutDebugPrint(() async {
        final s = FakeAccountsServer();
        s.onList = (_) async => ok({'employees': [{'id': 'x'}]});
        await show(tester, s, s.session());

        expect(errorBox('The employees could not be read.'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsNothing);
      });
    });

    testWidgets('a reply with no employees list says so', (tester) async {
      await withoutDebugPrint(() async {
        final s = FakeAccountsServer();
        s.onList = (_) async => ok({'somethingElse': 1});
        await show(tester, s, s.session());

        expect(errorBox('The employees could not be read.'), findsOneWidget);
      });
    });

    testWidgets('a reload that fails keeps the rows already shown', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());
      s.onList = (_) async => errorReply(500, 'Something went wrong. Please try again later.');

      await tapAndConfirm(tester, rowButton('Mabel', 'Deactivate'));
      await tester.pumpAndSettle();

      expect(errorBox('Something went wrong. Please try again later.'), findsOneWidget);
      expect(find.byType(AccountRow), findsNWidgets(5));
    });
  });

  group('Add employee', () {
    testWidgets('opens the popup, sends name and PIN, and shows the new employee after a reload', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await openAdd(tester);
      expect(inDialog(find.text('Add employee')), findsNWidgets(2));
      await fillDialog(tester, name: 'Candy', pin: '482913', confirm: '482913');
      await tester.tap(dialogButton('Add employee'));
      await tester.pumpAndSettle();

      final posts = s.sent('POST', '/api/employees');
      expect(posts.length, 1);
      expect(FakeAccountsServer.bodyOf(posts.single), {'name': 'Candy', 'pin': '482913'});
      expect(find.byType(Dialog), findsNothing);
      expect(s.count('GET', '/api/employees'), 2);
      expect(row('Candy'), findsOneWidget);
      expect(rowText('Candy', 'Activated'), findsOneWidget);
      expect(rowText('Candy', 'Never signed in'), findsOneWidget);
      expect(find.byType(AccountRow), findsNWidgets(6));
    });

    testWidgets('Confirm PIN is checked in the app and is not sent', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await openAdd(tester);
      await fillDialog(tester, name: 'Candy', pin: '482913', confirm: '482913');
      await tester.tap(dialogButton('Add employee'));
      await tester.pumpAndSettle();

      final body = FakeAccountsServer.bodyOf(s.sent('POST', '/api/employees').single)!;
      expect(body.keys.toSet(), {'name', 'pin'});
    });

    testWidgets('the name is trimmed and a leading zero in the PIN is kept as text', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await openAdd(tester);
      await fillDialog(tester, name: '  Candy ', pin: '012345', confirm: '012345');
      await tester.tap(dialogButton('Add employee'));
      await tester.pumpAndSettle();

      expect(FakeAccountsServer.bodyOf(s.sent('POST', '/api/employees').single), {'name': 'Candy', 'pin': '012345'});
    });

    testWidgets('a mismatch never reaches the server', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await openAdd(tester);
      await fillDialog(tester, name: 'Candy', pin: '482913', confirm: '482914');
      await tester.tap(dialogButton('Add employee'));
      await tester.pumpAndSettle();

      expect(s.count('POST', '/api/employees'), 0);
      expect(find.byType(Dialog), findsOneWidget);
      expect(errorBox("The PINs don't match."), findsOneWidget);
    });

    testWidgets('a taken name keeps the popup open with the 409 sentence, and the list is not reloaded', (tester) async {
      final s = FakeAccountsServer();
      s.onAdd = (_) async => errorReply(409, nameTakenSentence);
      await show(tester, s, s.session());

      await openAdd(tester);
      await fillDialog(tester, name: 'Mabel', pin: '482913', confirm: '482913');
      await tester.tap(dialogButton('Add employee'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(errorBox(nameTakenSentence), findsOneWidget);
      expect(s.count('GET', '/api/employees'), 1);
      expect(find.byType(AccountRow), findsNWidgets(5));
    });

    testWidgets('after a 409, a new name goes through', (tester) async {
      final s = FakeAccountsServer();
      var first = true;
      s.onAdd = (r) async {
        if (first) {
          first = false;
          return errorReply(409, nameTakenSentence);
        }
        final created = employeeJson(id: 200, name: FakeAccountsServer.bodyOf(r)!['name'] as String, lastSignInAt: null);
        s.employees.add(created);
        return ok(created, 201);
      };
      await show(tester, s, s.session());

      await openAdd(tester);
      await fillDialog(tester, name: 'Mabel', pin: '482913', confirm: '482913');
      await tester.tap(dialogButton('Add employee'));
      await tester.pumpAndSettle();
      await fillDialog(tester, name: 'Mabel Two');
      await tester.tap(dialogButton('Add employee'));
      await tester.pumpAndSettle();

      expect(s.count('POST', '/api/employees'), 2);
      expect(find.byType(Dialog), findsNothing);
      expect(row('Mabel Two'), findsOneWidget);
    });

    testWidgets('a 400 from the server shows its sentence in the popup', (tester) async {
      final s = FakeAccountsServer();
      s.onAdd = (_) async => errorReply(400, 'Enter a 6-digit PIN.');
      await show(tester, s, s.session());

      await openAdd(tester);
      await fillDialog(tester, name: 'Candy', pin: '482913', confirm: '482913');
      await tester.tap(dialogButton('Add employee'));
      await tester.pumpAndSettle();

      expect(errorBox('Enter a 6-digit PIN.'), findsOneWidget);
    });

    testWidgets('a 403 (Master mode ran out) shows its sentence in the popup', (tester) async {
      final s = FakeAccountsServer();
      s.onAdd = (_) async => errorReply(403, masterModeSentence);
      await show(tester, s, s.session());

      await openAdd(tester);
      await fillDialog(tester, name: 'Candy', pin: '482913', confirm: '482913');
      await tester.tap(dialogButton('Add employee'));
      await tester.pumpAndSettle();

      expect(errorBox(masterModeSentence), findsOneWidget);
    });

    testWidgets('Cancel sends nothing and does not reload', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await openAdd(tester);
      await fillDialog(tester, name: 'Candy', pin: '482913', confirm: '482913');
      await tester.tap(dialogCancel());
      await tester.pumpAndSettle();

      expect(s.count('POST', '/api/employees'), 0);
      expect(s.count('GET', '/api/employees'), 1);
      expect(find.byType(AccountRow), findsNWidgets(5));
    });

    testWidgets('an answer the app can\'t read says the employee was added, so they are not added twice', (tester) async {
      await withoutDebugPrint(() async {
        final s = FakeAccountsServer();
        s.onAdd = (_) async => ok({'id': 'x'}, 201);
        await show(tester, s, s.session());

        await openAdd(tester);
        await fillDialog(tester, name: 'Candy', pin: '482913', confirm: '482913');
        await tester.tap(dialogButton('Add employee'));
        await tester.pumpAndSettle();

        expect(
          errorBox('The employee was added, but their details could not be read. Check the list before adding them again.'),
          findsOneWidget,
        );
      });
    });

    testWidgets('an earlier action error is cleared when the popup opens', (tester) async {
      final s = FakeAccountsServer();
      s.onDeactivate = (_) async => errorReply(409, 'Some conflict.');
      await show(tester, s, s.session());
      await tapAndConfirm(tester, rowButton('Mabel', 'Deactivate'));
      await tester.pumpAndSettle();
      expect(errorBox('Some conflict.'), findsOneWidget);

      await openAdd(tester);

      expect(find.text('Some conflict.'), findsNothing);
      await tester.tap(dialogCancel());
      await tester.pumpAndSettle();
    });
  });

  group('Edit', () {
    testWidgets('opens the popup with the employee\'s name filled in', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await openEdit(tester, 'Mabel');

      expect(inDialog(find.text('Edit employee')), findsOneWidget);
      expect(tester.widget<TextField>(dialogField(0)).controller!.text, 'Mabel');
      expect(dialogButton('Save changes'), findsOneWidget);
    });

    testWidgets('a new name sends PUT /api/employees/{id} with a null PIN, then shows the new name', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await openEdit(tester, 'Mabel');
      await fillDialog(tester, name: 'Mabelle');
      await tester.tap(dialogButton('Save changes'));
      await tester.pumpAndSettle();

      final puts = s.sent('PUT', '/api/employees/2');
      expect(puts.length, 1);
      expect(FakeAccountsServer.bodyOf(puts.single), {'name': 'Mabelle', 'pin': null});
      expect(find.byType(Dialog), findsNothing);
      expect(s.count('GET', '/api/employees'), 2);
      expect(row('Mabelle'), findsOneWidget);
      expect(row('Mabel'), findsNothing);
    });

    testWidgets('a new PIN is sent with the name', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await openEdit(tester, 'Stan');
      await fillDialog(tester, pin: '654321', confirm: '654321');
      await tester.tap(dialogButton('Save changes'));
      await tester.pumpAndSettle();

      expect(FakeAccountsServer.bodyOf(s.sent('PUT', '/api/employees/3').single), {'name': 'Stan', 'pin': '654321'});
    });

    testWidgets('saving with nothing changed still sends the name, and the list reloads', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await openEdit(tester, 'Stan');
      await tester.tap(dialogButton('Save changes'));
      await tester.pumpAndSettle();

      expect(FakeAccountsServer.bodyOf(s.sent('PUT', '/api/employees/3').single), {'name': 'Stan', 'pin': null});
      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('a deactivated employee can be edited, and stays deactivated', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await openEdit(tester, 'Soos');
      await fillDialog(tester, name: 'Soos R');
      await tester.tap(dialogButton('Save changes'));
      await tester.pumpAndSettle();

      expect(s.count('PUT', '/api/employees/4'), 1);
      expect(rowText('Soos R', 'Deactivated'), findsOneWidget);
      expect(rowText('Soos R', 'Last sign-in 09/25/26'), findsOneWidget);
    });

    testWidgets('a name taken by someone else keeps the popup open with the 409 sentence', (tester) async {
      final s = FakeAccountsServer();
      s.onEdit = (_) async => errorReply(409, nameTakenSentence);
      await show(tester, s, s.session());

      await openEdit(tester, 'Mabel');
      await fillDialog(tester, name: 'Stan');
      await tester.tap(dialogButton('Save changes'));
      await tester.pumpAndSettle();

      expect(errorBox(nameTakenSentence), findsOneWidget);
      expect(tester.widget<TextField>(dialogField(0)).controller!.text, 'Stan');
      expect(s.count('GET', '/api/employees'), 1);
    });

    testWidgets('an employee deleted elsewhere shows the 404 sentence in the popup', (tester) async {
      final s = FakeAccountsServer();
      s.onEdit = (_) async => errorReply(404, noSuchEmployeeSentence);
      await show(tester, s, s.session());

      await openEdit(tester, 'Mabel');
      await tester.tap(dialogButton('Save changes'));
      await tester.pumpAndSettle();

      expect(errorBox(noSuchEmployeeSentence), findsOneWidget);
    });

    testWidgets('Cancel sends nothing', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await openEdit(tester, 'Mabel');
      await fillDialog(tester, name: 'Nope');
      await tester.tap(dialogCancel());
      await tester.pumpAndSettle();

      expect(s.count('PUT', '/api/employees/2'), 0);
      expect(row('Mabel'), findsOneWidget);
    });

    testWidgets('a mismatched PIN never reaches the server', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await openEdit(tester, 'Mabel');
      await fillDialog(tester, pin: '654321', confirm: '111111');
      await tester.tap(dialogButton('Save changes'));
      await tester.pumpAndSettle();

      expect(s.count('PUT', '/api/employees/2'), 0);
      expect(errorBox("The PINs don't match."), findsOneWidget);
    });

    testWidgets('editing your own PIN: the reload gets sessionEnded, and no sentence shows', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());
      s.onList = (_) async => errorReply(401, "You've been signed out. Sign in again.", code: 'sessionEnded');

      await openEdit(tester, 'Dipper');
      await fillDialog(tester, pin: '654321', confirm: '654321');
      await tester.tap(dialogButton('Save changes'));
      await tester.pumpAndSettle();

      expect(s.count('PUT', '/api/employees/1'), 1);
      expect(find.byType(ErrorBox), findsNothing);
      expect(find.text("You've been signed out. Sign in again."), findsNothing);
    });

    testWidgets('an answer the app can\'t read says the changes were saved', (tester) async {
      await withoutDebugPrint(() async {
        final s = FakeAccountsServer();
        s.onEdit = (_) async => ok({'id': 'x'});
        await show(tester, s, s.session());

        await openEdit(tester, 'Mabel');
        await tester.tap(dialogButton('Save changes'));
        await tester.pumpAndSettle();

        expect(
          errorBox("The changes were saved, but the employee's details could not be read. Reload the list to check."),
          findsOneWidget,
        );
      });
    });
  });

  group('Deactivate', () {
    testWidgets('asks "Are you sure you want to deactivate Mabel?" with No and Yes, and nothing else', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await tester.tap(rowButton('Mabel', 'Deactivate'));
      await tester.pumpAndSettle();

      expect(inDialog(find.text('Are you sure you want to deactivate Mabel?')), findsOneWidget);
      expect(inDialog(find.widgetWithText(OutlinedButton, 'No')), findsOneWidget);
      expect(dialogButton('Yes'), findsOneWidget);
      expect(inDialog(find.byType(Text)), findsNWidgets(3), reason: 'the question and the two buttons, no message');
      expect(s.sent('POST', '/api/employees/2/deactivate'), isEmpty, reason: 'nothing is sent before Yes');
    });

    testWidgets('No closes the question and changes nothing', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await tester.tap(rowButton('Mabel', 'Deactivate'));
      await tester.pumpAndSettle();
      await tester.tap(inDialog(find.widgetWithText(OutlinedButton, 'No')));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsNothing);
      expect(s.sent('POST', '/api/employees/2/deactivate'), isEmpty);
      expect(s.count('GET', '/api/employees'), 1, reason: 'no reload');
      expect(rowButton('Mabel', 'Deactivate'), findsOneWidget);
    });

    testWidgets('sends POST /api/employees/{id}/deactivate, reloads, and the row becomes Deactivated with Reactivate', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await tapAndConfirm(tester, rowButton('Mabel', 'Deactivate'));
      await tester.pumpAndSettle();

      final posts = s.sent('POST', '/api/employees/2/deactivate');
      expect(posts.length, 1);
      expect(posts.single.body, isEmpty);
      expect(s.count('GET', '/api/employees'), 2);
      expect(rowText('Mabel', 'Deactivated'), findsOneWidget);
      expect(rowText('Mabel', 'Last sign-in 10/07/26'), findsOneWidget);
      expect(rowButton('Mabel', 'Reactivate'), findsOneWidget);
      expect(rowButton('Mabel', 'Deactivate'), findsNothing);
      expect(find.byType(ErrorBox), findsNothing);
    });

    testWidgets('does not touch anyone else\'s row', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await tapAndConfirm(tester, rowButton('Mabel', 'Deactivate'));
      await tester.pumpAndSettle();

      expect(rowButton('Stan', 'Deactivate'), findsOneWidget);
      expect(rowButton('Soos', 'Reactivate'), findsOneWidget);
    });

    testWidgets('a loading wheel covers the page and blocks taps until the answer comes', (tester) async {
      final s = FakeAccountsServer();
      final pending = Completer<http.Response>();
      s.onDeactivate = (_) => pending.future;
      await show(tester, s, s.session());

      await tapAndConfirm(tester, rowButton('Mabel', 'Deactivate'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500)); // lets the question popup finish closing
      await tester.pump();

      expect(wheel(), findsOneWidget);
      expect(barrier(), findsOneWidget);

      await tester.tap(rowButton('Stan', 'Deactivate'), warnIfMissed: false);
      await tester.pump();
      expect(s.count('POST', '/deactivate'), 1);

      pending.complete(ok(employeeJson(id: 2, name: 'Mabel', activated: false)));
      await tester.pumpAndSettle();
      expect(wheel(), findsNothing);
      expect(barrier(), findsNothing);
    });

    testWidgets('your own account: the 409 sentence shows, with no reload', (tester) async {
      final s = FakeAccountsServer();
      s.onDeactivate = (_) async => errorReply(409, ownAccountSentence);
      // Employee 2 is signed in here, so the page offers Deactivate on employee 1 and the server refuses it anyway
      await show(tester, s, s.session(employeeId: 2));

      await tapAndConfirm(tester, rowButton('Dipper', 'Deactivate'));
      await tester.pumpAndSettle();

      expect(errorBox(ownAccountSentence), findsOneWidget);
      expect(s.count('GET', '/api/employees'), 1);
      expect(wheel(), findsNothing);
      expect(rowButton('Dipper', 'Deactivate'), findsOneWidget);
    });

    testWidgets('the signed-in employee\'s own Deactivate never sends anything', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await tester.tap(rowButton('Dipper', 'Deactivate'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(s.count('POST', '/deactivate'), 0);
    });

    testWidgets('an employee who no longer exists: the 404 sentence shows and the list reloads', (tester) async {
      final s = FakeAccountsServer();
      s.onDeactivate = (_) async {
        s.employees.removeWhere((e) => e['id'] == 2);
        return errorReply(404, noSuchEmployeeSentence);
      };
      await show(tester, s, s.session());

      await tapAndConfirm(tester, rowButton('Mabel', 'Deactivate'));
      await tester.pumpAndSettle();

      expect(errorBox(noSuchEmployeeSentence), findsOneWidget);
      expect(s.count('GET', '/api/employees'), 2);
      expect(row('Mabel'), findsNothing);
    });

    testWidgets('a 403 shows its sentence and does not reload', (tester) async {
      final s = FakeAccountsServer();
      s.onDeactivate = (_) async => errorReply(403, masterModeSentence);
      await show(tester, s, s.session());

      await tapAndConfirm(tester, rowButton('Mabel', 'Deactivate'));
      await tester.pumpAndSettle();

      expect(errorBox(masterModeSentence), findsOneWidget);
      expect(s.count('GET', '/api/employees'), 1);
    });

    testWidgets('a lost connection shows its sentence, and the wheel goes away', (tester) async {
      final s = FakeAccountsServer();
      s.onDeactivate = (_) async => throw http.ClientException('no route');
      await show(tester, s, s.session());

      await tapAndConfirm(tester, rowButton('Mabel', 'Deactivate'));
      await tester.pumpAndSettle();

      expect(errorBox("Can't reach the server. Check the connection and try again."), findsOneWidget);
      expect(wheel(), findsNothing);
      expect(s.count('GET', '/api/employees'), 1);
    });

    testWidgets('a code means ApiClient opened another screen, so no sentence shows', (tester) async {
      final s = FakeAccountsServer();
      s.onDeactivate = (_) async => errorReply(401, "You've been signed out. Sign in again.", code: 'sessionEnded');
      await show(tester, s, s.session());

      await tapAndConfirm(tester, rowButton('Mabel', 'Deactivate'));
      await tester.pumpAndSettle();

      expect(find.byType(ErrorBox), findsNothing);
      expect(wheel(), findsNothing);
    });

    testWidgets('the sentence from one action is cleared by the next one', (tester) async {
      final s = FakeAccountsServer();
      var fail = true;
      s.onDeactivate = (r) async {
        if (fail) return errorReply(409, 'Some conflict.');
        s.employees.firstWhere((e) => e['id'] == 3)['isActivated'] = false;
        return ok(s.employees.firstWhere((e) => e['id'] == 3));
      };
      await show(tester, s, s.session());
      await tapAndConfirm(tester, rowButton('Mabel', 'Deactivate'));
      await tester.pumpAndSettle();
      expect(errorBox('Some conflict.'), findsOneWidget);

      fail = false;
      await tapAndConfirm(tester, rowButton('Stan', 'Deactivate'));
      await tester.pumpAndSettle();

      expect(find.text('Some conflict.'), findsNothing);
      expect(rowButton('Stan', 'Reactivate'), findsOneWidget);
    });
  });

  group('Reactivate', () {
    testWidgets('asks "Are you sure you want to reactivate Soos?" first', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await tester.tap(rowButton('Soos', 'Reactivate'));
      await tester.pumpAndSettle();

      expect(inDialog(find.text('Are you sure you want to reactivate Soos?')), findsOneWidget);
      expect(s.sent('POST', '/api/employees/4/reactivate'), isEmpty);
    });

    testWidgets('sends POST /api/employees/{id}/reactivate, reloads, and the row becomes Activated with Deactivate', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await tapAndConfirm(tester, rowButton('Soos', 'Reactivate'));
      await tester.pumpAndSettle();

      final posts = s.sent('POST', '/api/employees/4/reactivate');
      expect(posts.length, 1);
      expect(posts.single.body, isEmpty);
      expect(s.count('GET', '/api/employees'), 2);
      expect(rowText('Soos', 'Activated'), findsOneWidget);
      expect(rowText('Soos', 'Last sign-in 09/25/26'), findsOneWidget);
      expect(rowButton('Soos', 'Deactivate'), findsOneWidget);
      expect(rowButton('Soos', 'Reactivate'), findsNothing);
    });

    testWidgets('a loading wheel covers the page until the answer comes', (tester) async {
      final s = FakeAccountsServer();
      final pending = Completer<http.Response>();
      s.onReactivate = (_) => pending.future;
      await show(tester, s, s.session());

      await tapAndConfirm(tester, rowButton('Soos', 'Reactivate'));
      await tester.pump();
      expect(wheel(), findsOneWidget);

      pending.complete(ok(employeeJson(id: 4, name: 'Soos')));
      await tester.pumpAndSettle();
      expect(wheel(), findsNothing);
    });

    testWidgets('an employee who no longer exists: the 404 sentence shows and the list reloads', (tester) async {
      final s = FakeAccountsServer();
      s.onReactivate = (_) async => errorReply(404, noSuchEmployeeSentence);
      await show(tester, s, s.session());

      await tapAndConfirm(tester, rowButton('Soos', 'Reactivate'));
      await tester.pumpAndSettle();

      expect(errorBox(noSuchEmployeeSentence), findsOneWidget);
      expect(s.count('GET', '/api/employees'), 2);
    });

    testWidgets('a 403 shows its sentence and does not reload', (tester) async {
      final s = FakeAccountsServer();
      s.onReactivate = (_) async => errorReply(403, masterModeSentence);
      await show(tester, s, s.session());

      await tapAndConfirm(tester, rowButton('Soos', 'Reactivate'));
      await tester.pumpAndSettle();

      expect(errorBox(masterModeSentence), findsOneWidget);
      expect(s.count('GET', '/api/employees'), 1);
    });

    testWidgets('deactivate then reactivate brings the row back to how it started', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session());

      await tapAndConfirm(tester, rowButton('Mabel', 'Deactivate'));
      await tester.pumpAndSettle();
      await tapAndConfirm(tester, rowButton('Mabel', 'Reactivate'));
      await tester.pumpAndSettle();

      expect(rowText('Mabel', 'Activated'), findsOneWidget);
      expect(rowText('Mabel', 'Last sign-in 10/07/26'), findsOneWidget);
      expect(rowButton('Mabel', 'Deactivate'), findsOneWidget);
    });
  });

  group('Master mode', () {
    testWidgets('off at the start: nothing is requested, and the message shows', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session(master: false));

      expect(s.requests, isEmpty);
      expect(find.textContaining('Master mode is off'), findsOneWidget);
      expect(find.byType(AccountRow), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('turning it on loads the list', (tester) async {
      final s = FakeAccountsServer();
      final session = s.session(master: false);
      await show(tester, s, session);

      session.masterMode = true;
      await tester.pumpAndSettle();

      expect(s.count('GET', '/api/employees'), 1);
      expect(find.byType(AccountRow), findsNWidgets(5));
      expect(find.textContaining('Master mode is off'), findsNothing);
    });

    testWidgets('turning it off hides the list and the settings, and asks for nothing', (tester) async {
      final s = FakeAccountsServer();
      final session = s.session();
      await show(tester, s, session);

      session.masterMode = false;
      await tester.pumpAndSettle();

      expect(find.byType(AccountRow), findsNothing);
      expect(inPage(find.text('180 days')), findsNothing);
      expect(find.textContaining('Master mode is off'), findsOneWidget);
      expect(s.requests.length, 1);
    });

    testWidgets('turning it off and on again reloads the list', (tester) async {
      final s = FakeAccountsServer();
      final session = s.session();
      await show(tester, s, session);

      session.masterMode = false;
      await tester.pumpAndSettle();
      session.masterMode = true;
      await tester.pumpAndSettle();

      expect(s.count('GET', '/api/employees'), 2);
      expect(find.byType(AccountRow), findsNWidgets(5));
    });

    testWidgets('turning it on when it is already on does not reload', (tester) async {
      final s = FakeAccountsServer();
      final session = s.session();
      await show(tester, s, session);

      session.masterMode = true;
      await tester.pumpAndSettle();

      expect(s.count('GET', '/api/employees'), 1);
    });

    testWidgets('while it is off the + button does nothing', (tester) async {
      final s = FakeAccountsServer();
      await show(tester, s, s.session(master: false));

      await tester.tap(find.byTooltip('Add employee'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('a first load that failed because of Master mode loads once it is turned on', (tester) async {
      final s = FakeAccountsServer();
      var refuse = true;
      s.onList = (_) async => refuse ? errorReply(403, masterModeSentence) : ok({'employees': s.employees});
      final session = s.session();
      await show(tester, s, session);
      expect(errorBox(masterModeSentence), findsOneWidget);

      refuse = false;
      session.masterMode = false;
      await tester.pumpAndSettle();
      session.masterMode = true;
      await tester.pumpAndSettle();

      expect(find.byType(ErrorBox), findsNothing);
      expect(find.byType(AccountRow), findsNWidgets(5));
    });
  });

  group('slow answers', () {
    testWidgets('an older answer that arrives late does not replace a newer one', (tester) async {
      final s = FakeAccountsServer();
      final first = Completer<http.Response>();
      final second = Completer<http.Response>();
      var calls = 0;
      s.onList = (_) => (++calls == 1) ? first.future : second.future;
      final session = s.session();
      useScreen(tester, const Size(1400, 2600));
      await tester.pumpWidget(s.app(AccountsScreen(api: s.api, session: session)));
      await tester.pump();
      // Master mode off and on again starts a second request while the first is still out
      session.masterMode = false;
      await tester.pump();
      session.masterMode = true;
      await tester.pump();
      expect(calls, 2);

      second.complete(ok({'employees': [employeeJson(id: 7, name: 'Newer', lastSignInAt: null)]}));
      await tester.pumpAndSettle();
      first.complete(ok({'employees': [employeeJson(id: 8, name: 'Older', lastSignInAt: null)]}));
      await tester.pumpAndSettle();

      expect(row('Newer'), findsOneWidget);
      expect(row('Older'), findsNothing);
    });

    testWidgets('an older failure that arrives late does not show over a newer list', (tester) async {
      final s = FakeAccountsServer();
      final first = Completer<http.Response>();
      var calls = 0;
      s.onList = (_) async {
        if (++calls == 1) return first.future;
        return ok({'employees': s.employees});
      };
      final session = s.session();
      useScreen(tester, const Size(1400, 2600));
      await tester.pumpWidget(s.app(AccountsScreen(api: s.api, session: session)));
      await tester.pump();
      session.masterMode = false;
      await tester.pump();
      session.masterMode = true;
      await tester.pumpAndSettle();
      expect(find.byType(AccountRow), findsNWidgets(5));

      first.complete(errorReply(500, 'Something went wrong. Please try again later.'));
      await tester.pumpAndSettle();

      expect(find.byType(ErrorBox), findsNothing);
      expect(find.byType(AccountRow), findsNWidgets(5));
    });
  });

  group('leaving the page', () {
    testWidgets('an answer that comes after the page is gone does not crash', (tester) async {
      final s = FakeAccountsServer();
      final pending = Completer<http.Response>();
      s.onList = (_) => pending.future;
      useScreen(tester, const Size(1400, 2600));
      await tester.pumpWidget(s.app(AccountsScreen(api: s.api, session: s.session())));
      await tester.pump();

      await tester.pumpWidget(s.app(const SizedBox()));
      pending.complete(ok({'employees': s.employees}));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('the screen stops listening to the session when it goes', (tester) async {
      final s = FakeAccountsServer();
      final session = s.session(master: false);
      await show(tester, s, session);

      await tester.pumpWidget(s.app(const SizedBox()));
      session.masterMode = true;
      await tester.pumpAndSettle();

      expect(s.requests, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });
}
