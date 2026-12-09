import 'package:flutter_test/flutter_test.dart';
import 'package:imp_app/models/audit_entry.dart';

/// An entry in the shape from IMP-Back's docs/api/audit-log.md, with any field replaced
AuditEntry entryWith(Map<String, dynamic> changes) => AuditEntry.fromJson({
      'id': 1,
      'timestamp': '2026-12-05T17:00:00Z',
      'employee': {'id': 1, 'name': 'Dipper'},
      'isElevated': false,
      'device': {'id': 1, 'name': 'Processing tablet'},
      'action': 'EDITED',
      'targetType': 'BOX',
      'targetId': 6789,
      'targetLabel': '#6789',
      'details': null,
      ...changes,
    });

void main() {
  group('Action column', () {
    test('known actions read as words', () {
      expect(entryWith({'action': 'EDITED'}).actionText, 'Edited');
      expect(entryWith({'action': 'PERMANENTLY_DELETED'}).actionText, 'Permanently deleted');
    });

    test('an action the app has never seen shows as plain text instead of failing', () {
      expect(entryWith({'action': 'ARCHIVED'}).actionText, 'Archived');
      expect(entryWith({'action': 'MOVED_TO_STORAGE'}).actionText, 'Moved to storage');
      expect(entryWith({'action': ''}).actionText, '', reason: 'an empty action must not throw');
    });
  });

  group('Target column', () {
    test('each known type, as wireframe 14 shows it', () {
      expect(entryWith({}).targetText, 'Box #6789');
      expect(entryWith({'targetType': 'BUILDING', 'targetLabel': 'Back Garage'}).targetText, 'Building Back Garage');
      expect(entryWith({'targetType': 'CATEGORY', 'targetLabel': 'Tools'}).targetText, 'Category Tools');
      expect(entryWith({'targetType': 'EMPLOYEE', 'targetLabel': 'Soos'}).targetText, 'Employee Soos');
      expect(entryWith({'targetType': 'MASTER', 'targetLabel': 'master@example.com'}).targetText, 'Master Account');
    });

    test('a type the app has never seen shows its name and label, not "Master Account"', () {
      expect(entryWith({'targetType': 'SHELF', 'targetLabel': 'A3'}).targetText, 'Shelf A3');
      expect(entryWith({'targetType': 'PRINTER_PROFILE', 'targetLabel': 'Front desk'}).targetText,
          'Printer profile Front desk');
    });
  });

  group('Timestamp', () {
    test('the server\'s UTC time becomes the tablet\'s local time', () {
      // 5:41 PM on the tablet, sent by the server in UTC (10:41 PM UTC when the tablet is on Eastern time)
      final local = DateTime(2026, 12, 5, 17, 41);
      final entry = entryWith({'timestamp': local.toUtc().toIso8601String()});

      expect(entry.timestamp.isUtc, isFalse);
      expect(entry.timestamp.hour, 17);
      expect(entry.timestamp.minute, 41);
      expect(entry.timestamp.day, 5);
    });
  });
}
