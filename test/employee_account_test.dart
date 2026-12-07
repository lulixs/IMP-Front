import 'package:flutter_test/flutter_test.dart';
import 'package:imp_app/models/employee_account.dart';

void main() {
  group('EmployeeAccount.fromJson', () {
    test('reads every field', () {
      final e = EmployeeAccount.fromJson({
        'id': 4,
        'name': 'Grace Kim',
        'isActivated': true,
        'lastSignInAt': '2026-11-17T13:02:00Z',
      });

      expect(e.id, 4);
      expect(e.name, 'Grace Kim');
      expect(e.isActivated, isTrue);
      expect(e.lastSignInAt, DateTime.utc(2026, 11, 17, 13, 2));
    });

    test('reads the time as UTC, so the page can show it in the tablet\'s time zone', () {
      final e = EmployeeAccount.fromJson({
        'id': 1,
        'name': 'A',
        'isActivated': true,
        'lastSignInAt': '2026-11-17T13:02:00Z',
      });

      expect(e.lastSignInAt!.isUtc, isTrue);
    });

    test('a null lastSignInAt means the employee never signed in', () {
      final e = EmployeeAccount.fromJson({'id': 1, 'name': 'A', 'isActivated': true, 'lastSignInAt': null});

      expect(e.lastSignInAt, isNull);
    });

    test('a deactivated employee', () {
      final e = EmployeeAccount.fromJson({'id': 4, 'name': 'Soos', 'isActivated': false, 'lastSignInAt': null});

      expect(e.isActivated, isFalse);
    });

    test('keeps a name with spaces, accents and emoji as it is', () {
      final e = EmployeeAccount.fromJson({'id': 1, 'name': 'José 🎄 Núñez', 'isActivated': true, 'lastSignInAt': null});

      expect(e.name, 'José 🎄 Núñez');
    });

    test('ignores fields it does not know', () {
      final e = EmployeeAccount.fromJson({
        'id': 1,
        'name': 'A',
        'isActivated': true,
        'lastSignInAt': null,
        'somethingNew': 7,
      });

      expect(e.id, 1);
    });

    test('a missing field is an error, which the screen turns into "could not be read"', () {
      expect(() => EmployeeAccount.fromJson({'id': 1, 'name': 'A', 'lastSignInAt': null}), throwsA(anything));
      expect(() => EmployeeAccount.fromJson({'id': 1, 'isActivated': true, 'lastSignInAt': null}), throwsA(anything));
      expect(() => EmployeeAccount.fromJson({'name': 'A', 'isActivated': true, 'lastSignInAt': null}), throwsA(anything));
    });

    test('a field of the wrong type is an error', () {
      expect(
        () => EmployeeAccount.fromJson({'id': '1', 'name': 'A', 'isActivated': true, 'lastSignInAt': null}),
        throwsA(anything),
      );
      expect(
        () => EmployeeAccount.fromJson({'id': 1, 'name': 'A', 'isActivated': 'yes', 'lastSignInAt': null}),
        throwsA(anything),
      );
    });

    test('a time that is not a date is an error', () {
      expect(
        () => EmployeeAccount.fromJson({'id': 1, 'name': 'A', 'isActivated': true, 'lastSignInAt': 'yesterday'}),
        throwsA(anything),
      );
    });
  });
}
