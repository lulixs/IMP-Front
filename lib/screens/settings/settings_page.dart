import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../api/settings_api.dart';
import '../../appearance.dart';
import '../../idle_sign_out.dart';
import '../../models/alert_list.dart';
import '../../models/preferences.dart';
import '../../models/store_settings.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common.dart';

/// The Settings page, opened by tapping the name card at the bottom of the sidebar.
///
/// Your preferences: the employee's own theme and box number style (IMP-Back docs/api/preferences.md). Anyone can
/// change their own, Master mode or not, and each choice is saved as soon as it is tapped.
///
/// Store settings: the alert threshold, idle sign-out, session length, and tablet sign-in length
/// (docs/api/settings.md). Everyone can see them. They can be changed only while Master mode is on, and are saved
/// together with Save settings. Turning Master mode off puts back the saved values.
class SettingsPage extends StatefulWidget {
  final ApiClient api;

  /// The current sign-in, passed on to the AppShell. Its Master mode decides whether the store settings can change.
  final Session session;

  const SettingsPage({super.key, required this.api, required this.session});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

/// One store setting's row: where it sits in StoreSettings, and what the page says about it.
typedef _Field = ({String label, String unit, String help, int max, int Function(StoreSettings s) read});

class _SettingsPageState extends State<SettingsPage> {
  late final SettingsApi _api = SettingsApi(widget.api);

  static final List<_Field> _fields = [
    (
      label: 'Alert threshold',
      unit: 'days',
      help: 'How long a racked box can stay in storage before it raises an alert.',
      max: StoreSettings.maxAlertThresholdDays,
      read: (s) => s.alertThresholdDays,
    ),
    (
      label: 'Idle sign-out',
      unit: 'minutes',
      help: 'How long a tablet can go untouched before the employee is signed out.',
      max: StoreSettings.maxIdleTimeoutMinutes,
      read: (s) => s.idleTimeoutMinutes,
    ),
    (
      label: 'Session length',
      unit: 'hours',
      help: 'How long an employee stays signed in before they have to sign in again.',
      max: StoreSettings.maxSessionTokenHours,
      read: (s) => s.sessionTokenHours,
    ),
    (
      label: 'Tablet sign-in',
      unit: 'days',
      help: 'How long a tablet stays approved before the Master account has to sign it back in.',
      max: StoreSettings.maxDeviceTokenDays,
      read: (s) => s.deviceTokenDays,
    ),
  ];

  /// One text field per store setting, in the order of [_fields].
  final _controllers = [for (var i = 0; i < 4; i++) TextEditingController()];

  /// The store settings as the server last sent them. Null while loading, or if loading failed.
  StoreSettings? _saved;

  /// Why the store settings couldn't load, shown with Try again.
  String? _loadError;

  bool _savingStore = false;
  bool _savingPreferences = false;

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

  /// Shows [settings] in the fields, and hands the idle sign-out time to the running timer, so a change made on
  /// this tablet or another one takes effect here as soon as this page sees it.
  void _fill(StoreSettings settings) {
    IdleSignOut.instance?.timeout = Duration(minutes: settings.idleTimeoutMinutes);
    for (var i = 0; i < _fields.length; i++) {
      _controllers[i].text = '${_fields[i].read(settings)}';
    }
  }

  /// The number typed in field [i], or null if it is blank or outside its limits.
  int? _valueOf(int i) {
    final value = int.tryParse(_controllers[i].text);
    if (value == null || value < 1 || value > _fields[i].max) return null;
    return value;
  }

  /// The four typed values, or null if any of them breaks its limits.
  StoreSettings? get _typed {
    final values = [for (var i = 0; i < _fields.length; i++) _valueOf(i)];
    if (values.contains(null)) return null;
    return StoreSettings(
      alertThresholdDays: values[0]!,
      idleTimeoutMinutes: values[1]!,
      sessionTokenHours: values[2]!,
      deviceTokenDays: values[3]!,
    );
  }

  bool get _canSaveStore {
    final typed = _typed;
    return widget.session.masterMode && !_savingStore && typed != null && typed != _saved;
  }

  Future<void> _saveStore() async {
    final typed = _typed;
    if (!_canSaveStore || typed == null) return;
    setState(() => _savingStore = true);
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
      if (mounted) setState(() => _savingStore = false);
    }
  }

  /// A new alert threshold changes which boxes raise an alert, so the Alerts badge is counted again right away
  /// (GET /api/alerts, IMP-Back docs/api/alerts.md) instead of waiting for the dashboard or the Alerts page.
  Future<void> _refreshAlertCount() async {
    try {
      final json = await widget.api.get('/api/alerts', screen: 'Settings');
      widget.session.alertCount = AlertList.fromJson(json as Map<String, dynamic>).boxes.length;
    } catch (e) {
      // The settings are saved either way. The badge catches up the next time the dashboard or Alerts page loads.
      debugPrint('Alert count refresh failed: $e');
    }
  }

  /// Saves one changed preference. The page changes once the server has it, so a failed save changes nothing.
  Future<void> _savePreferences(Preferences wanted) async {
    if (wanted == appearance.preferences || _savingPreferences) return;
    setState(() => _savingPreferences = true);
    try {
      appearance.apply(await _api.savePreferences(wanted));
    } on ApiException catch (e) {
      if (e.code == null) _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _savingPreferences = false);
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
      active: Section.settings,
      // Redraws when Master mode is turned on or off from the sidebar.
      child: ListenableBuilder(listenable: widget.session, builder: (context, _) => _page()),
    );
  }

  Widget _page() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Settings', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(widget.session.employeeName, style: TextStyle(fontSize: 13.5, color: AppColors.ink2)),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _preferencesCard(),
                    const SizedBox(height: 16),
                    _storeCard(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _preferencesCard() {
    final current = appearance.preferences;
    return _Card(
      title: 'Your preferences',
      subtitle: 'Only for you. They follow you to any tablet you sign in on.',
      children: [
        const FieldLabel('Theme'),
        SegmentedButton<AppTheme>(
          showSelectedIcon: false,
          segments: [
            for (final theme in AppTheme.values)
              ButtonSegment(value: theme, label: Text(theme.label), icon: _Swatch(theme.palette)),
          ],
          selected: {current.theme},
          onSelectionChanged:
              _savingPreferences ? null : (picked) => _savePreferences(current.copyWith(theme: picked.first)),
        ),
        const SizedBox(height: 18),
        const FieldLabel('Box numbers'),
        SegmentedButton<BoxNumberFormat>(
          showSelectedIcon: false,
          segments: [
            for (final format in BoxNumberFormat.values) ButtonSegment(value: format, label: Text(format.example)),
          ],
          selected: {current.boxNumberFormat},
          onSelectionChanged: _savingPreferences
              ? null
              : (picked) => _savePreferences(current.copyWith(boxNumberFormat: picked.first)),
        ),
        const Hint('Printed labels always show four digits, like #0012.'),
      ],
    );
  }

  Widget _storeCard() {
    final masterMode = widget.session.masterMode;
    return _Card(
      title: 'Store settings',
      subtitle: masterMode
          ? 'These apply to every tablet.'
          : 'These apply to every tablet. Turn on Master mode to change them.',
      trailing: masterMode ? null : Icon(Icons.lock_outline, size: 18, color: AppColors.ink3),
      children: [
        if (_loadError != null)
          _LoadError(message: _loadError!, onRetry: _retry)
        else if (_saved == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          for (var i = 0; i < _fields.length; i++) _numberRow(i, enabled: masterMode),
          const Hint('A new session length or tablet sign-in applies from the next sign-in.'),
          if (masterMode) ...[
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: PrimaryButton(
                _savingStore ? 'Saving...' : 'Save settings',
                expand: false,
                onPressed: _canSaveStore ? _saveStore : null,
              ),
            ),
          ],
        ],
      ],
    );
  }

  /// One store setting: its name and what it does on the left, the number on the right.
  Widget _numberRow(int i, {required bool enabled}) {
    final field = _fields[i];
    final typed = _controllers[i].text;
    final showError = enabled && _valueOf(i) == null;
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
              enabled: enabled,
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

/// A card with a title and a line under it, like the cards on the Box page.
class _Card extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;
  final List<Widget> children;

  const _Card({required this.title, required this.subtitle, this.trailing, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
              ?trailing,
            ],
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(fontSize: 13, color: AppColors.ink2)),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

/// A small circle in a theme's colors, so the theme buttons show what each one looks like: its selected sidebar
/// item's color, ringed with its sidebar.
class _Swatch extends StatelessWidget {
  final AppPalette palette;
  const _Swatch(this.palette);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.navOn,
        border: Border.all(color: palette.sidebar, width: 4),
      ),
    );
  }
}

/// Shown in the store card when the settings can't load: why, and Try again.
class _LoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: TextStyle(fontSize: 13.5, color: AppColors.ink2)),
        const SizedBox(height: 12),
        SecondaryButton('Try again', expand: false, onPressed: onRetry),
      ],
    );
  }
}
