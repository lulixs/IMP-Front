/// The store-wide settings from GET /api/settings (IMP-Back docs/api/settings.md). Everyone can see them on the
/// Settings page, and only Master mode can change them.
class StoreSettings {
  final int alertThresholdDays;
  final int idleTimeoutMinutes;
  final int sessionTokenHours;
  final int deviceTokenDays;

  const StoreSettings({
    required this.alertThresholdDays,
    required this.idleTimeoutMinutes,
    required this.sessionTokenHours,
    required this.deviceTokenDays,
  });

  /// The limits from settings.md. The server checks them too.
  static const maxAlertThresholdDays = 3650;
  static const maxIdleTimeoutMinutes = 60;
  static const maxSessionTokenHours = 24;
  static const maxDeviceTokenDays = 365;

  factory StoreSettings.fromJson(Map<String, dynamic> json) => StoreSettings(
        alertThresholdDays: json['alertThresholdDays'] as int,
        idleTimeoutMinutes: json['idleTimeoutMinutes'] as int,
        sessionTokenHours: json['sessionTokenHours'] as int,
        deviceTokenDays: json['deviceTokenDays'] as int,
      );

  Map<String, dynamic> toJson() => {
        'alertThresholdDays': alertThresholdDays,
        'idleTimeoutMinutes': idleTimeoutMinutes,
        'sessionTokenHours': sessionTokenHours,
        'deviceTokenDays': deviceTokenDays,
      };

  @override
  bool operator ==(Object other) =>
      other is StoreSettings &&
      other.alertThresholdDays == alertThresholdDays &&
      other.idleTimeoutMinutes == idleTimeoutMinutes &&
      other.sessionTokenHours == sessionTokenHours &&
      other.deviceTokenDays == deviceTokenDays;

  @override
  int get hashCode => Object.hash(alertThresholdDays, idleTimeoutMinutes, sessionTokenHours, deviceTokenDays);
}
