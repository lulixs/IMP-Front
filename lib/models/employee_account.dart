/// One employee in `GET /api/employees` (IMP-Back docs/api/accounts.md). The PIN is never sent back.
class EmployeeAccount {
  final int id;
  final String name;

  /// False for a deactivated employee, who can't sign in.
  final bool isActivated;

  /// When the employee last signed in (UTC), or null if they never have.
  final DateTime? lastSignInAt;

  const EmployeeAccount({
    required this.id,
    required this.name,
    required this.isActivated,
    required this.lastSignInAt,
  });

  factory EmployeeAccount.fromJson(Map<String, dynamic> json) {
    final signIn = json['lastSignInAt'] as String?;
    return EmployeeAccount(
      id: json['id'] as int,
      name: json['name'] as String,
      isActivated: json['isActivated'] as bool,
      // "2026-11-17T13:02:00Z" parses as UTC. The page shows it in the tablet's time zone.
      lastSignInAt: signIn == null ? null : DateTime.parse(signIn),
    );
  }
}
