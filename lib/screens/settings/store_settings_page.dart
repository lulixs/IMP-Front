import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../api/settings_api.dart';
import '../../appearance.dart';
import '../../idle_sign_out.dart';
import '../../models/alert_list.dart';
import '../../models/store_settings.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common.dart';
import '../../widgets/pull_to_refresh.dart';
import 'settings_widgets.dart';

/// Store Settings, a Master page in the sidebar under Audit Log: the alert threshold, idle sign-out, session length,
/// tablet sign-in length, and the default tablet theme for the screens shown while no one is signed in
/// (IMP-Back docs/api/settings.md). They are saved together with Save settings. Like the other Master pages, it
/// shows only a note while Master mode is off, and turning Master mode off puts back the saved values.
class StoreSettingsPage extends StatefulWidget {
  final ApiClient api;

  /// The current sign-in, passed on to the AppShell. The page shows only a note while its Master mode is off.
  final Session session;

  const StoreSettingsPage({super.key, required this.api, required this.session});

  @override
  State<StoreSettingsPage> createState() => _StoreSettingsPageState();
}

/// One store setting's row: where it sits in StoreSettings, and what the page says about it.
typedef _Field = ({String label, String unit, String help, int max, int Function(StoreSettings s) read});

class _StoreSettingsPageState extends State<StoreSettingsPage> {
  late final SettingsApi _api = SettingsApi(widget.api);

  static final List<_Field> _fields = [
    (
      label: 'Alert threshold',
      unit: 'days',
      help: 'How long a racked box can stay in storage before it raises an alert',
      max: StoreSettings.maxAlertThresholdDays,
      read: (s) => s.alertThresholdDays,
    ),
    (
      label: 'Idle sign-out',
      unit: 'minutes',
      help: 'How long a tablet can go untouched before the employee is automatically signed out',
      max: StoreSettings.maxIdleTimeoutMinutes,
      read: (s) => s.idleTimeoutMinutes,
    ),
    (
      label: 'Session length',
      unit: 'hours',
      help: 'How long an employee can stay signed in before they must sign in again',
      max: StoreSettings.maxSessionTokenHours,
      read: (s) => s.sessionTokenHours,
    ),
    (
      label: 'Tablet sign-in',
      unit: 'days',
      help: 'How long a tablet stays approved before the Master Account has to reauthenticate it',
      max: StoreSettings.maxDeviceTokenDays,
      read: (s) => s.deviceTokenDays,
    ),
  ];

  /// One text field per store setting, in the order of [_fields].
  final _controllers = [for (var i = 0; i < 4; i++) TextEditingController()];

  /// The store settings as the server last sent them. Null while loading, or if loading failed.
  StoreSettings? _saved;

  /// The default tablet theme picked on the page, saved with the numbers. Null until the settings load.
  AppTheme? _defaultTabletTheme;

  /// Why the store settings couldn't load, shown with Try again.
  String? _loadError;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSessionChanged);
    _load();
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  /// Turning Master mode off throws away anything typed but not saved.
  void _onSessionChanged() {
    if (!widget.session.masterMode && _saved != null) _fill(_saved!);
  }

  /// Try again: back to the spinner, then load.
  void _retry() {
    setState(() {
      _saved = null;
      _loadError = null;
    });
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await _api.settings();
      if (!mounted) return;
      _fill(settings);
      setState(() => _saved = settings);
    } on ApiException catch (e) {
      if (!mounted || e.code != null) return;
      setState(() => _loadError = e.message);
    }
  }

  /// Pull to refresh: loads the saved settings again, unless something is typed but not saved, which a reload would
  /// throw away. Then it says so and leaves the fields as they are.
  Future<void> _refresh() async {
    if (_saved != null && _typed != _saved) {
      _showMessage('Save settings first, or your changes would be lost.');
      return;
    }
    // A failed load shows its sentence with Try again, as the first load does
    setState(() => _loadError = null);
    await _load();
  }

  /// Shows [settings] in the fields, and hands the idle sign-out time to the running timer and the default tablet theme
  /// to the app, so a change made on this tablet or another one takes effect here as soon as this page sees it.
  void _fill(StoreSettings settings) {
    IdleSignOut.instance?.timeout = Duration(minutes: settings.idleTimeoutMinutes);
    rememberDefaultTabletTheme(settings.defaultTabletTheme);
    for (var i = 0; i < _fields.length; i++) {
      _controllers[i].text = '${_fields[i].read(settings)}';
    }
    _defaultTabletTheme = settings.defaultTabletTheme;
  }

  /// The number typed in field [i], or null if it is blank or outside its limits.
  int? _valueOf(int i) {
    final value = int.tryParse(_controllers[i].text);
    if (value == null || value < 1 || value > _fields[i].max) return null;
    return value;
  }

  /// The four typed values and the picked default tablet theme, or null if any number breaks its limits.
  StoreSettings? get _typed {
    final values = [for (var i = 0; i < _fields.length; i++) _valueOf(i)];
    if (values.contains(null) || _defaultTabletTheme == null) return null;
    return StoreSettings(
      alertThresholdDays: values[0]!,
      idleTimeoutMinutes: values[1]!,
      sessionTokenHours: values[2]!,
      deviceTokenDays: values[3]!,
      defaultTabletTheme: _defaultTabletTheme!,
    );
  }

  bool get _canSave {
    final typed = _typed;
    return widget.session.masterMode && !_saving && typed != null && typed != _saved;
  }

  Future<void> _save() async {
    final typed = _typed;
    if (!_canSave || typed == null) return;
    setState(() => _saving = true);
    try {
      final saved = await _api.saveSettings(typed);
      if (!mounted) return;
      final thresholdChanged = saved.alertThresholdDays != _saved?.alertThresholdDays;
      _fill(saved);
      setState(() => _saved = saved);
      _showMessage('Store settings saved.');
      if (thresholdChanged) _refreshAlertCount();
    } on ApiException catch (e) {
      // A set code means ApiClient already opened another screen (D-168)
      if (e.code == null) _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// A new alert threshold changes which boxes raise an alert, so the Alerts badge is counted again right away
  /// (GET /api/alerts, IMP-Back docs/api/alerts.md) instead of waiting for the dashboard or the Alerts page.
  Future<void> _refreshAlertCount() async {
    try {
      final json = await widget.api.get('/api/alerts', screen: 'Store Settings');
      widget.session.alertCount = AlertList.fromJson(json as Map<String, dynamic>).boxes.length;
    } catch (e) {
      // The settings are saved either way. The badge catches up the next time the dashboard or Alerts page loads.
      debugPrint('Alert count refresh failed: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      session: widget.session,
      active: Section.storeSettings,
      // Redraws when Master mode is turned on or off from the sidebar.
      child: ListenableBuilder(listenable: widget.session, builder: (context, _) => _page()),
    );
  }

  Widget _page() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsHeader(
          title: 'Store Settings',
          below: Text(
            'Global store settings are set for the entire store.',
            style: TextStyle(fontSize: 14, color: AppColors.ink2),
          ),
        ),
        // Pull to refresh only in Master mode: with it off there is only a note, and nothing to load
        Expanded(
          child: widget.session.masterMode
              ? PullToRefresh(
                  onRefresh: _refresh,
                  child: SettingsBody(physics: const AlwaysScrollableScrollPhysics(), children: [_body()]),
                )
              : SettingsBody(children: [_body()]),
        ),
      ],
    );
  }

  Widget _body() {
    if (!widget.session.masterMode) return const NoteBox('Turn on Master mode to change the store settings.');
    if (_loadError != null) return SettingsLoadError(message: _loadError!, onRetry: _retry);
    if (_saved == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return SettingsCard(
      children: [
        for (var i = 0; i < _fields.length; i++) _numberRow(i),
        const SizedBox(height: 18),
        const Text('Default tablet theme', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        ThemePicker(
          key: const ValueKey('default-tablet-theme'),
          selected: _defaultTabletTheme!,
          onPicked: (theme) => setState(() => _defaultTabletTheme = theme),
        ),
        const SizedBox(height: 28),
        Align(
          alignment: Alignment.centerRight,
          child: PrimaryButton(
            _saving ? 'Saving...' : 'Save settings',
            expand: false,
            onPressed: _canSave ? _save : null,
          ),
        ),
      ],
    );
  }

  /// One store setting: its name and what it does on the left, the number on the right.
  Widget _numberRow(int i) {
    final field = _fields[i];
    final typed = _controllers[i].text;
    final showError = _valueOf(i) == null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(field.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(field.help, style: TextStyle(fontSize: 13, color: AppColors.ink2)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 170,
            child: TextField(
              key: ValueKey('setting-$i'),
              controller: _controllers[i],
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                suffixText: field.unit,
                errorText: showError ? (typed.isEmpty ? 'Enter a number' : '1 to ${field.max}') : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
