import '../models/preferences.dart';
import '../models/store_settings.dart';
import 'api_client.dart';
import 'api_exception.dart';

/// Calls for the Settings page: the store settings (IMP-Back docs/api/settings.md) and the signed-in employee's own
/// preferences (docs/api/preferences.md). Each throws ApiException like every other call, including when the reply
/// isn't in the contract's shape, so callers only ever have ApiException to catch.
class SettingsApi {
  final ApiClient _api;
  const SettingsApi(this._api);

  static const _screen = 'Settings';

  /// GET /api/settings. Any signed-in employee.
  Future<StoreSettings> settings() async {
    return _read(await _api.get('/api/settings', screen: _screen), StoreSettings.fromJson);
  }

  /// PUT /api/settings. Master mode only. Returns what the server saved.
  Future<StoreSettings> saveSettings(StoreSettings settings) async {
    return _read(await _api.put('/api/settings', screen: _screen, body: settings.toJson()), StoreSettings.fromJson);
  }

  /// GET /api/preferences.
  Future<Preferences> preferences() async {
    return _read(await _api.get('/api/preferences', screen: _screen), Preferences.fromJson);
  }

  /// PUT /api/preferences. Returns what the server saved.
  Future<Preferences> savePreferences(Preferences preferences) async {
    return _read(
      await _api.put('/api/preferences', screen: _screen, body: preferences.toJson()),
      Preferences.fromJson,
    );
  }

  /// Turns a reply into [T], or throws ApiException if it is empty or the wrong shape.
  T _read<T>(dynamic json, T Function(Map<String, dynamic> json) fromJson) {
    try {
      if (json is Map<String, dynamic>) return fromJson(json);
    } on TypeError {
      // A field is missing or the wrong type. Falls through to the exception below.
    }
    throw ApiException('The server sent back data that could not be read.', screen: _screen);
  }
}
