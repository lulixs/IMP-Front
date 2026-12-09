/// One tablet on the Signed-in Devices page, in the shape from IMP-Back's docs/api/devices.md.
class Device {
  final int id;
  final String name;

  /// True for the tablet showing the page. The card gets the "This device" tag.
  final bool isThisTablet;

  /// The employee signed in on it, or null when no one is.
  final String? activeEmployeeName;

  /// Whether Master mode is on there. Always false when no one is signed in.
  final bool isElevated;

  /// The tablet's last request to the server, in the tablet's local time.
  final DateTime lastActivityAt;

  const Device({
    required this.id,
    required this.name,
    required this.isThisTablet,
    required this.activeEmployeeName,
    required this.isElevated,
    required this.lastActivityAt,
  });

  bool get signedIn => activeEmployeeName != null;

  factory Device.fromJson(Map<String, dynamic> json) {
    final employee = json['activeEmployee'] as Map<String, dynamic>?;
    return Device(
      id: json['id'] as int,
      name: json['name'] as String,
      isThisTablet: json['isThisTablet'] as bool,
      activeEmployeeName: employee?['name'] as String?,
      isElevated: json['isElevated'] as bool,
      // The server sends UTC, the page shows the tablet's local time
      lastActivityAt: DateTime.parse(json['lastActivityAt'] as String).toLocal(),
    );
  }
}
