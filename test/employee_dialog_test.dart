import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imp_app/api/api_exception.dart';
import 'package:imp_app/screens/accounts/employee_dialog.dart';
import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/common.dart';

import 'accounts_test_support.dart';
import 'box_test_support.dart';

// The name and PIN popup (wireframe 10b) on its own. The test gives it a pretend onSubmit and checks what the
// popup sends it, what it refuses to send, and what it does with the answer. It never talks to a server.
// Opening it from the page, and the real requests, are in accounts_screen_test.

/// One call of onSubmit.
class Call {
  final String name;
  final String? pin;
  Call(this.name, this.pin);
}

void main() {
  // What the test's "Open" button got back, and whether it has
  String? result;
  bool closed = false;
  final calls = <Call>[];

  setUp(() {
    result = null;
    closed = false;
    calls.clear();
  });

  // Shows a page with an Open button, taps it, and leaves the popup open
  Future<void> openDialog(
    WidgetTester tester, {
    bool pinRequired = true,
    String title = 'Add employee',
    String confirmLabel = 'Add employee',
    String initialName = '',
    Future<String> Function(String name, String? pin)? onSubmit,
  }) async {
    useScreen(tester, const Size(900, 1000));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await showEmployeeDialog<String>(
                    context,
                    title: title,
                    confirmLabel: confirmLabel,
                    pinRequired: pinRequired,
                    initialName: initialName,
                    onSubmit: (name, pin) {
                      calls.add(Call(name, pin));
                      return (onSubmit ?? (_, _) async => 'saved')(name, pin);
                    },
                  );
                  closed = true;
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Finder field(int index) => find.byType(TextField).at(index);
  Finder nameField() => field(0);
  Finder pinField() => field(1);
  Finder confirmField() => field(2);
  Finder confirmButton(String label) => find.widgetWithText(FilledButton, label);
  Finder cancelButton() => find.widgetWithText(OutlinedButton, 'Cancel');

  String textOf(WidgetTester tester, Finder f) => tester.widget<TextField>(f).controller!.text;
  bool obscured(WidgetTester tester, Finder f) =>
      tester.widget<EditableText>(find.descendant(of: f, matching: find.byType(EditableText))).obscureText;

  Future<void> fill(WidgetTester tester, {String? name, String? pin, String? confirm}) async {
    if (name != null) await tester.enterText(nameField(), name);
    if (pin != null) await tester.enterText(pinField(), pin);
    if (confirm != null) await tester.enterText(confirmField(), confirm);
    await tester.pump();
  }

  Future<void> tapAdd(WidgetTester tester, {String label = 'Add employee'}) async {
    await tester.tap(confirmButton(label));
    await tester.pumpAndSettle();
  }

  Finder error(String message) => find.descendant(of: find.byType(ErrorBox), matching: find.text(message));

  group('Add employee: what it shows', () {
    testWidgets('has the title, the three fields and the two buttons from the wireframe', (tester) async {
      await openDialog(tester);

      expect(find.text('Add employee'), findsNWidgets(2)); // the title and the button
      expect(find.text('Name'), findsOneWidget);
      expect(find.text('6-digit PIN'), findsOneWidget);
      expect(find.text('Confirm PIN'), findsOneWidget);
      expect(find.text('Shown in the sign-in dropdown'), findsOneWidget);
      expect(cancelButton(), findsOneWidget);
      expect(confirmButton('Add employee'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(3));
    });

    testWidgets('the fields start empty and there is no error', (tester) async {
      await openDialog(tester);

      expect(textOf(tester, nameField()), isEmpty);
      expect(textOf(tester, pinField()), isEmpty);
      expect(textOf(tester, confirmField()), isEmpty);
      expect(find.byType(ErrorBox), findsNothing);
    });

    testWidgets('has no hint about keeping the current PIN, since there is none yet', (tester) async {
      await openDialog(tester);

      expect(find.textContaining('Leave both blank'), findsNothing);
    });

    testWidgets('the name field is ready to type in', (tester) async {
      await openDialog(tester);

      expect(tester.widget<EditableText>(find.descendant(of: nameField(), matching: find.byType(EditableText))).focusNode.hasFocus, isTrue);
    });

    testWidgets('both PIN fields show dots, and the name does not', (tester) async {
      await openDialog(tester);

      expect(obscured(tester, nameField()), isFalse);
      expect(obscured(tester, pinField()), isTrue);
      expect(obscured(tester, confirmField()), isTrue);
    });

    testWidgets('the PIN fields open the number keyboard', (tester) async {
      await openDialog(tester);

      expect(tester.widget<TextField>(pinField()).keyboardType, TextInputType.number);
      expect(tester.widget<TextField>(confirmField()).keyboardType, TextInputType.number);
    });
  });

  group('typing', () {
    testWidgets('the PIN fields take digits only', (tester) async {
      await openDialog(tester);

      await fill(tester, pin: '12ab34', confirm: 'x9y8');

      expect(textOf(tester, pinField()), '1234');
      expect(textOf(tester, confirmField()), '98');
    });

    testWidgets('the PIN fields stop at 6 digits', (tester) async {
      await openDialog(tester);

      await fill(tester, pin: '1234567890', confirm: '9876543210');

      expect(textOf(tester, pinField()), '123456');
      expect(textOf(tester, confirmField()), '987654');
    });

    testWidgets('spaces never get into a PIN', (tester) async {
      await openDialog(tester);

      await fill(tester, pin: ' 12 34 ');

      expect(textOf(tester, pinField()), '1234');
    });

    testWidgets('the name stops at 100 characters', (tester) async {
      await openDialog(tester);

      await fill(tester, name: 'n' * 105);

      expect(textOf(tester, nameField()), 'n' * 100);
    });

    testWidgets('no character counter is drawn under the fields', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '123456');

      expect(find.text('5/100'), findsNothing);
      expect(find.text('6/6'), findsNothing);
    });
  });

  group('Add employee: what it refuses to send', () {
    testWidgets('a blank name', (tester) async {
      await openDialog(tester);
      await fill(tester, pin: '123456', confirm: '123456');

      await tapAdd(tester);

      expect(error('Enter an employee name.'), findsOneWidget);
      expect(calls, isEmpty);
      expect(closed, isFalse);
    });

    testWidgets('a name of only spaces', (tester) async {
      await openDialog(tester);
      await fill(tester, name: '     ', pin: '123456', confirm: '123456');

      await tapAdd(tester);

      expect(error('Enter an employee name.'), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('no PIN at all', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy');

      await tapAdd(tester);

      expect(error('Enter a 6-digit PIN.'), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('a PIN of 5 digits, even when Confirm PIN matches', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '12345', confirm: '12345');

      await tapAdd(tester);

      expect(error('Enter a 6-digit PIN.'), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('a PIN of 5 digits with Confirm PIN left blank', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '12345');

      await tapAdd(tester);

      expect(error('Enter a 6-digit PIN.'), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('a PIN and Confirm PIN that differ', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '123456', confirm: '123457');

      await tapAdd(tester);

      expect(error("The PINs don't match."), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('a PIN with Confirm PIN left blank', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '123456');

      await tapAdd(tester);

      expect(error("The PINs don't match."), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('Confirm PIN typed but the PIN left blank', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', confirm: '123456');

      await tapAdd(tester);

      expect(error("The PINs don't match."), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('a short PIN that differs from a short Confirm PIN is a mismatch', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '123', confirm: '456');

      await tapAdd(tester);

      expect(error("The PINs don't match."), findsOneWidget);
    });

    testWidgets('the name is checked before the PIN', (tester) async {
      await openDialog(tester);
      await fill(tester, pin: '12', confirm: '99');

      await tapAdd(tester);

      expect(error('Enter an employee name.'), findsOneWidget);
      expect(find.byType(ErrorBox), findsOneWidget);
    });

    testWidgets('only one problem shows at a time, and the typed text stays', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '123', confirm: '456');

      await tapAdd(tester);

      expect(find.byType(ErrorBox), findsOneWidget);
      expect(textOf(tester, nameField()), 'Candy');
      expect(textOf(tester, pinField()), '123');
      expect(textOf(tester, confirmField()), '456');
    });

    testWidgets('fixing the problem and tapping again sends it, and the old sentence goes', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '123456', confirm: '654321');
      await tapAdd(tester);
      expect(error("The PINs don't match."), findsOneWidget);

      await fill(tester, confirm: '123456');
      await tapAdd(tester);

      expect(calls.length, 1);
      expect(find.byType(ErrorBox), findsNothing);
      expect(closed, isTrue);
    });
  });

  group('Add employee: what it sends', () {
    testWidgets('the name and PIN, then closes with the result', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');

      await tapAdd(tester);

      expect(calls.length, 1);
      expect(calls.single.name, 'Candy');
      expect(calls.single.pin, '482913');
      expect(closed, isTrue);
      expect(result, 'saved');
      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('the name is trimmed', (tester) async {
      await openDialog(tester);
      await fill(tester, name: '   Candy  ', pin: '482913', confirm: '482913');

      await tapAdd(tester);

      expect(calls.single.name, 'Candy');
    });

    testWidgets('spaces inside the name are kept', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Mary  Jane', pin: '482913', confirm: '482913');

      await tapAdd(tester);

      expect(calls.single.name, 'Mary  Jane');
    });

    testWidgets('a PIN with a leading zero stays a string with its zero', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '012345', confirm: '012345');

      await tapAdd(tester);

      expect(calls.single.pin, '012345');
    });

    testWidgets('a name of 100 characters is sent whole', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'n' * 100, pin: '482913', confirm: '482913');

      await tapAdd(tester);

      expect(calls.single.name.length, 100);
    });

    testWidgets('the Return key on Confirm PIN sends it too', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(calls.length, 1);
      expect(closed, isTrue);
    });

    testWidgets('the Return key with a mismatch shows the sentence and sends nothing', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '482913', confirm: '111111');

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(error("The PINs don't match."), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('the popup sends the PIN as the only thing it never trims', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '000000', confirm: '000000');

      await tapAdd(tester);

      expect(calls.single.pin, '000000');
    });
  });

  group('Cancel', () {
    testWidgets('closes without sending, and returns null', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');

      await tester.tap(cancelButton());
      await tester.pumpAndSettle();

      expect(calls, isEmpty);
      expect(closed, isTrue);
      expect(result, isNull);
      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('tapping outside the popup does not close it', (tester) async {
      await openDialog(tester);
      await fill(tester, name: 'Candy');

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(textOf(tester, nameField()), 'Candy');
    });
  });

  group('while the server is answering', () {
    testWidgets('the buttons and fields wait, and the popup stays open', (tester) async {
      final pending = Completer<String>();
      await openDialog(tester, onSubmit: (_, _) => pending.future);
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');

      await tester.tap(confirmButton('Add employee'));
      await tester.pump();

      expect(tester.widget<FilledButton>(confirmButton('Add employee')).onPressed, isNull);
      expect(tester.widget<OutlinedButton>(cancelButton()).onPressed, isNull);
      expect(tester.widget<TextField>(nameField()).enabled, isFalse);
      expect(tester.widget<TextField>(pinField()).enabled, isFalse);
      expect(tester.widget<TextField>(confirmField()).enabled, isFalse);
      expect(find.byType(Dialog), findsOneWidget);

      pending.complete('done');
      await tester.pumpAndSettle();
      expect(result, 'done');
    });

    testWidgets('a second tap while waiting does not send again', (tester) async {
      final pending = Completer<String>();
      await openDialog(tester, onSubmit: (_, _) => pending.future);
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');

      await tester.tap(confirmButton('Add employee'));
      await tester.pump();
      await tester.tap(confirmButton('Add employee'), warnIfMissed: false);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(calls.length, 1);
      pending.complete('done');
      await tester.pumpAndSettle();
    });

    testWidgets('the Back button cannot close it while waiting', (tester) async {
      final pending = Completer<String>();
      await openDialog(tester, onSubmit: (_, _) => pending.future);
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');
      await tester.tap(confirmButton('Add employee'));
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pump();

      expect(find.byType(Dialog), findsOneWidget);
      pending.complete('done');
      await tester.pumpAndSettle();
    });
  });

  group('when the server says no', () {
    ApiException refusal(String message, {int status = 409, String? code}) =>
        ApiException(message, screen: 'Accounts', statusCode: status, code: code);

    testWidgets('a taken name: the popup stays open with the server\'s sentence and keeps everything typed', (tester) async {
      await openDialog(tester, onSubmit: (_, _) async => throw refusal(nameTakenSentence));
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');

      await tapAdd(tester);

      expect(error(nameTakenSentence), findsOneWidget);
      expect(find.byType(Dialog), findsOneWidget);
      expect(closed, isFalse);
      expect(textOf(tester, nameField()), 'Candy');
      expect(textOf(tester, pinField()), '482913');
      expect(textOf(tester, confirmField()), '482913');
    });

    testWidgets('the buttons and fields work again after the refusal', (tester) async {
      await openDialog(tester, onSubmit: (_, _) async => throw refusal(nameTakenSentence));
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');

      await tapAdd(tester);

      expect(tester.widget<FilledButton>(confirmButton('Add employee')).onPressed, isNotNull);
      expect(tester.widget<OutlinedButton>(cancelButton()).onPressed, isNotNull);
      expect(tester.widget<TextField>(nameField()).enabled, isTrue);
      expect(tester.widget<TextField>(pinField()).enabled, isTrue);
    });

    testWidgets('changing the name and tapping again sends the new one and closes', (tester) async {
      var first = true;
      await openDialog(tester, onSubmit: (name, _) async {
        if (first) {
          first = false;
          throw refusal(nameTakenSentence);
        }
        return 'saved $name';
      });
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');
      await tapAdd(tester);

      await fill(tester, name: 'Candace');
      await tapAdd(tester);

      expect(calls.map((c) => c.name).toList(), ['Candy', 'Candace']);
      expect(calls.last.pin, '482913');
      expect(result, 'saved Candace');
      expect(find.byType(ErrorBox), findsNothing);
    });

    testWidgets('a 400 from the server shows its sentence too', (tester) async {
      await openDialog(tester, onSubmit: (_, _) async => throw refusal('Enter a 6-digit PIN.', status: 400));
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');

      await tapAdd(tester);

      expect(error('Enter a 6-digit PIN.'), findsOneWidget);
    });

    testWidgets('a lost connection shows its sentence', (tester) async {
      await openDialog(tester, onSubmit: (_, _) async => throw ApiException(
        "Can't reach the server. Check the connection and try again.",
        screen: 'Accounts',
      ));
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');

      await tapAdd(tester);

      expect(error("Can't reach the server. Check the connection and try again."), findsOneWidget);
    });

    testWidgets('an error with a code means ApiClient opened another screen, so the popup just closes', (tester) async {
      await openDialog(tester, onSubmit: (_, _) async =>
          throw refusal("You've been signed out. Sign in again.", status: 401, code: 'sessionEnded'));
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');

      await tapAdd(tester);

      expect(find.byType(Dialog), findsNothing);
      expect(closed, isTrue);
      expect(result, isNull);
      expect(find.text("You've been signed out. Sign in again."), findsNothing);
    });

    testWidgets('an error that is not an ApiException shows a plain sentence and stays open', (tester) async {
      await withoutDebugPrint(() async {
        await openDialog(tester, onSubmit: (_, _) async => throw StateError('boom'));
        await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');

        await tapAdd(tester);

        expect(error('The employee could not be saved.'), findsOneWidget);
        expect(find.byType(Dialog), findsOneWidget);
        expect(find.textContaining('boom'), findsNothing);
      });
    });

    testWidgets('Cancel works after a refusal', (tester) async {
      await openDialog(tester, onSubmit: (_, _) async => throw refusal(nameTakenSentence));
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');
      await tapAdd(tester);

      await tester.tap(cancelButton());
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsNothing);
      expect(result, isNull);
    });

    testWidgets('a new tap clears the old sentence before the answer comes', (tester) async {
      var first = true;
      final pending = Completer<String>();
      await openDialog(tester, onSubmit: (_, _) {
        if (first) {
          first = false;
          return Future<String>.error(refusal(nameTakenSentence));
        }
        return pending.future;
      });
      await fill(tester, name: 'Candy', pin: '482913', confirm: '482913');
      await tapAdd(tester);
      expect(find.byType(ErrorBox), findsOneWidget);

      await tester.tap(confirmButton('Add employee'));
      await tester.pump();

      expect(find.byType(ErrorBox), findsNothing);
      pending.complete('ok');
      await tester.pumpAndSettle();
    });
  });

  group('Edit employee', () {
    Future<void> openEdit(WidgetTester tester, {String name = 'Mabel', Future<String> Function(String, String?)? onSubmit}) =>
        openDialog(
          tester,
          pinRequired: false,
          title: 'Edit employee',
          confirmLabel: 'Save changes',
          initialName: name,
          onSubmit: onSubmit,
        );

    testWidgets('has its own title, button and labels, and fills in the name', (tester) async {
      await openEdit(tester);

      expect(find.text('Edit employee'), findsOneWidget);
      expect(confirmButton('Save changes'), findsOneWidget);
      expect(find.text('New 6-digit PIN (optional)'), findsOneWidget);
      expect(find.text('Confirm new PIN'), findsOneWidget);
      expect(find.text('6-digit PIN'), findsNothing);
      expect(textOf(tester, nameField()), 'Mabel');
      expect(textOf(tester, pinField()), isEmpty);
      expect(textOf(tester, confirmField()), isEmpty);
    });

    testWidgets('says that blank keeps the PIN and that a new one signs the employee out', (tester) async {
      await openEdit(tester);

      expect(
        find.text('Leave both blank to keep the current PIN. A new PIN signs the employee out of every tablet.'),
        findsOneWidget,
      );
    });

    testWidgets('both PINs blank sends the name and a null PIN, which keeps the PIN', (tester) async {
      await openEdit(tester);

      await tapAdd(tester, label: 'Save changes');

      expect(calls.single.name, 'Mabel');
      expect(calls.single.pin, isNull);
      expect(closed, isTrue);
    });

    testWidgets('a new name with the PINs blank', (tester) async {
      await openEdit(tester);
      await fill(tester, name: '  Mabelle ');

      await tapAdd(tester, label: 'Save changes');

      expect(calls.single.name, 'Mabelle');
      expect(calls.single.pin, isNull);
    });

    testWidgets('a new PIN with a matching confirmation is sent', (tester) async {
      await openEdit(tester);
      await fill(tester, pin: '654321', confirm: '654321');

      await tapAdd(tester, label: 'Save changes');

      expect(calls.single.name, 'Mabel');
      expect(calls.single.pin, '654321');
    });

    testWidgets('a new PIN with a leading zero keeps it', (tester) async {
      await openEdit(tester);
      await fill(tester, pin: '000123', confirm: '000123');

      await tapAdd(tester, label: 'Save changes');

      expect(calls.single.pin, '000123');
    });

    testWidgets('a PIN typed without a confirmation is a mismatch', (tester) async {
      await openEdit(tester);
      await fill(tester, pin: '654321');

      await tapAdd(tester, label: 'Save changes');

      expect(error("The PINs don't match."), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('a confirmation typed without a PIN is a mismatch', (tester) async {
      await openEdit(tester);
      await fill(tester, confirm: '654321');

      await tapAdd(tester, label: 'Save changes');

      expect(error("The PINs don't match."), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('a new PIN that is too short is refused, even when it matches', (tester) async {
      await openEdit(tester);
      await fill(tester, pin: '123', confirm: '123');

      await tapAdd(tester, label: 'Save changes');

      expect(error('Enter a 6-digit PIN.'), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('two different PINs are refused', (tester) async {
      await openEdit(tester);
      await fill(tester, pin: '654321', confirm: '654322');

      await tapAdd(tester, label: 'Save changes');

      expect(error("The PINs don't match."), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('clearing the name is refused', (tester) async {
      await openEdit(tester);
      await fill(tester, name: '');

      await tapAdd(tester, label: 'Save changes');

      expect(error('Enter an employee name.'), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('a name taken by someone else keeps the popup open with the sentence', (tester) async {
      await openEdit(tester, onSubmit: (_, _) async => throw ApiException(nameTakenSentence, screen: 'Accounts', statusCode: 409));
      await fill(tester, name: 'Stan');

      await tapAdd(tester, label: 'Save changes');

      expect(error(nameTakenSentence), findsOneWidget);
      expect(textOf(tester, nameField()), 'Stan');
    });

    testWidgets('an employee who no longer exists shows the 404 sentence', (tester) async {
      await openEdit(tester, onSubmit: (_, _) async => throw ApiException(noSuchEmployeeSentence, screen: 'Accounts', statusCode: 404));

      await tapAdd(tester, label: 'Save changes');

      expect(error(noSuchEmployeeSentence), findsOneWidget);
    });

    testWidgets('Cancel closes it without sending', (tester) async {
      await openEdit(tester);
      await fill(tester, name: 'Changed', pin: '654321', confirm: '654321');

      await tester.tap(cancelButton());
      await tester.pumpAndSettle();

      expect(calls, isEmpty);
      expect(result, isNull);
    });

    testWidgets('a name with accents and emoji is kept as typed', (tester) async {
      await openEdit(tester, name: 'José');
      expect(textOf(tester, nameField()), 'José');
      await fill(tester, name: 'José 🎄');

      await tapAdd(tester, label: 'Save changes');

      expect(calls.single.name, 'José 🎄');
    });
  });

  group('narrow screens', () {
    testWidgets('fits a phone-width window without overflowing, with the error showing', (tester) async {
      await openDialog(tester);
      tester.view.physicalSize = const Size(360, 700);
      await tester.pumpAndSettle();
      await fill(tester, name: 'Candy', pin: '1', confirm: '2');

      await tapAdd(tester);

      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorBox), findsOneWidget);
    });
  });
}
