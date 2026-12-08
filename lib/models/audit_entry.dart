/// One row of the Audit Log
class AuditEntry {
  final int id;
  final DateTime timestamp;
  final String employeeName;
  final bool isElevated;
  final String deviceName;
  final String action;
  final String targetType;
  final String targetLabel;

  const AuditEntry({
    required this.id,
    required this.timestamp,
    required this.employeeName,
    required this.isElevated,
    required this.deviceName,
    required this.action,
    required this.targetType,
    required this.targetLabel,
  });

  factory AuditEntry.fromJson(Map<String, dynamic> json) {
    return AuditEntry(
      id: json['id'] as int,
      // The server sends UTC, the page shows the tablet's local time
      timestamp: DateTime.parse(json['timestamp'] as String).toLocal(),
      employeeName: (json['employee'] as Map<String, dynamic>)['name'] as String,
      isElevated: json['isElevated'] as bool,
      deviceName: (json['device'] as Map<String, dynamic>)['name'] as String,
      action: json['action'] as String,
      targetType: json['targetType'] as String,
      targetLabel: json['targetLabel'] as String,
    );
  }

  // The Action column: PERMANENTLY_DELETED becomes "Permanently deleted". An action the app doesn't know yet
  // shows the same way, so a new one on the server never stops the list from loading.
  String get actionText => _words(action);

  // The Target column says what changed
  String get targetText {
    return switch (targetType) {
      'BOX' => 'Box $targetLabel',
      'BUILDING' => 'Building $targetLabel',
      'CATEGORY' => 'Category $targetLabel',
      'EMPLOYEE' => 'Employee $targetLabel',
      'MASTER' => 'Master account',
      // A type the app doesn't know yet: its name in words, then the label, like "Shelf A3"
      _ => '${_words(targetType)} $targetLabel'.trim(),
    };
  }

  /// SOME_VALUE becomes "Some value". Empty stays empty.
  static String _words(String value) {
    final words = value.toLowerCase().replaceAll('_', ' ');
    return words.isEmpty ? words : words[0].toUpperCase() + words.substring(1);
  }
}

/// One page of entries. nextBefore is null when there are no older entries.
class AuditLogPage {
  final List<AuditEntry> entries;
  final int? nextBefore;

  const AuditLogPage({required this.entries, required this.nextBefore});

  factory AuditLogPage.fromJson(Map<String, dynamic> json) {
    return AuditLogPage(
      entries: [for (final e in json['entries'] as List) AuditEntry.fromJson(e as Map<String, dynamic>)],
      nextBefore: json['nextBefore'] as int?,
    );
  }
}