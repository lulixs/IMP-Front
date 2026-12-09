import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../api/settings_api.dart';
import '../../appearance.dart';
import '../../models/preferences.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common.dart';
import 'settings_widgets.dart';

/// The Preferences page, opened by tapping the name card at the bottom of the sidebar: the employee's own theme and
/// box number style (IMP-Back docs/api/preferences.md). Anyone can change their own, Master mode or not, and each
/// choice is saved as soon as it is tapped. The store settings are on their own Master page (StoreSettingsPage).
class PreferencesPage extends StatefulWidget {
  final ApiClient api;

  /// The current sign-in, passed on to the AppShell.
  final Session session;

  const PreferencesPage({super.key, required this.api, required this.session});

  @override
  State<PreferencesPage> createState() => _PreferencesPageState();
}

class _PreferencesPageState extends State<PreferencesPage> {
  late final SettingsApi _api = SettingsApi(widget.api);

  bool _saving = false;

  /// Saves one changed preference. The page changes once the server has it, so a failed save changes nothing.
  Future<void> _save(Preferences wanted) async {
    if (wanted == appearance.preferences || _saving) return;
    setState(() => _saving = true);
    try {
      appearance.apply(await _api.savePreferences(wanted));
    } on ApiException catch (e) {
      // A set code means ApiClient already opened another screen (D-168)
      if (e.code == null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = appearance.preferences;
    return AppShell(
      session: widget.session,
      active: Section.preferences,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsHeader(title: 'Preferences', below: _NamePill(widget.session.employeeName)),
          Expanded(
            child: SettingsBody(
              children: [
                SettingsCard(
                  title: 'User Preferences',
                  children: [
                    const FieldLabel('Theme'),
                    ThemePicker(
                      key: const ValueKey('theme'),
                      selected: current.theme,
                      onPicked: _saving ? null : (theme) => _save(current.copyWith(theme: theme)),
                    ),
                    const SizedBox(height: 18),
                    const FieldLabel('Box number display'),
                    SegmentedButton<BoxNumberFormat>(
                      showSelectedIcon: false,
                      segments: [
                        for (final format in BoxNumberFormat.values)
                          ButtonSegment(value: format, label: Text(format.example)),
                      ],
                      selected: {current.boxNumberFormat},
                      onSelectionChanged: _saving
                          ? null
                          : (picked) => _save(current.copyWith(boxNumberFormat: picked.first)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The signed-in employee's name under the page title, in a round pill in the theme's selected-item color.
class _NamePill extends StatelessWidget {
  final String name;
  const _NamePill(this.name);

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('name-pill'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: AppColors.navOn, borderRadius: BorderRadius.circular(999)),
      child: Text(name, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.onNavOn)),
    );
  }
}
