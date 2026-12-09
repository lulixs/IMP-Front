import 'package:flutter_test/flutter_test.dart';
import 'package:imp_app/models/device.dart';

// Device.fromJson reads the shape in IMP-Back's docs/api/devices.md.
void main() {
  test('reads a tablet with someone signed in', () {
    final d = Device.fromJson({
      'id': 1,
      'name': 'Processing tablet',
      'isThisTablet': true,
      'activeEmployee': {'id': 4, 'name': 'Grace Kim'},
      'isElevated': true,
      'lastActivityAt': '2026-11-19T19:44:00Z',
    });

    expect(d.id, 1);
    expect(d.name, 'Processing tablet');
    expect(d.isThisTablet, isTrue);
    expect(d.activeEmployeeName, 'Grace Kim');
    expect(d.signedIn, isTrue);
    expect(d.isElevated, isTrue);
    // Kept in the tablet's local time, and still the same moment
    expect(d.lastActivityAt.isUtc, isFalse);
    expect(d.lastActivityAt.toUtc(), DateTime.utc(2026, 11, 19, 19, 44));
  });

  test('reads a tablet with no one signed in', () {
    final d = Device.fromJson({
      'id': 2,
      'name': 'Storage trailer tablet',
      'isThisTablet': false,
      'activeEmployee': null,
      'isElevated': false,
      'lastActivityAt': '2026-11-12T15:10:00Z',
    });

    expect(d.activeEmployeeName, isNull);
    expect(d.signedIn, isFalse);
    expect(d.isElevated, isFalse);
  });
}
