import '../theme.dart';

/// The store-wide settings from GET /api/settings (IMP-Back docs/api/settings.md). Everyone can see them on the
/// Settings page, and only Master mode can change them.
class StoreSettings {
  final int alertThresholdDays;
  final int idleTimeoutMinutes;
  final int sessionTokenHours;
  final int deviceTokenDays;

  /// The theme every tablet uses while no one is signed in, in its dark version (see Appearance).
  final AppTheme defaultTabletTheme;

  const StoreSettings({
    required this.alertThresholdDays,
    required this.idleTimeoutMinutes,
    required this.sessionTokenHours,
    required this.deviceTokenDays,
    this.defaultTabletTheme = AppTheme.rift,
  });

  /// The limits from settings.md. The server checks them too.
  static const maxAlertThresholdDays = 365;
  static const maxIdleTimeoutMinutes = 60;
  static const maxSessionTokenHours = 24;
  static const maxDeviceTokenDays = 365;

  factory StoreSettings.fromJson(Map<String, dynamic> json) => StoreSettings(
        alertThresholdDays: json['alertThresholdDays'] as int,
        idleTimeoutMinutes: json['idleTimeoutMinutes'] as int,
        sessionTokenHours: json['sessionTokenHours'] as int,
        deviceTokenDays: json['deviceTokenDays'] as int,
        // Rift for a theme the app doesn't know, like the preferences' theme. A reply without one is from a server
        // that doesn't have the setting, so it can't be read, instead of showing Rift as if it were saved.
        defaultTabletTheme: AppTheme.fromName(json['defaultTabletTheme'] as String),
      );

  Map<String, dynamic> toJson() => {
        'alertThresholdDays': alertThresholdDays,
        'idleTimeoutMinutes': idleTimeoutMinutes,
        'sessionTokenHours': sessionTokenHours,
        'deviceTokenDays': deviceTokenDays,
        'defaultTabletTheme': defaultTabletTheme.name,
      };

  @override
  bool operator ==(Object other) =>
      other is StoreSettings &&
      other.alertThresholdDays == alertThresholdDays &&
      other.idleTimeoutMinutes == idleTimeoutMinutes &&
      other.sessionTokenHours == sessionTokenHours &&
      other.deviceTokenDays == deviceTokenDays &&
      other.defaultTabletTheme == defaultTabletTheme;

  @override
  int get hashCode =>
      Object.hash(alertThresholdDays, idleTimeoutMinutes, sessionTokenHours, deviceTokenDays, defaultTabletTheme);

  /// These settings with a different default tablet theme.
  StoreSettings copyWith({AppTheme? defaultTabletTheme}) => StoreSettings(
        alertThresholdDays: alertThresholdDays,
        idleTimeoutMinutes: idleTimeoutMinutes,
        sessionTokenHours: sessionTokenHours,
        deviceTokenDays: deviceTokenDays,
        defaultTabletTheme: defaultTabletTheme ?? this.defaultTabletTheme,
      );
}
