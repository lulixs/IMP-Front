import 'package:flutter/foundation.dart';

import 'api/token_store.dart';
import 'models/preferences.dart';
import 'theme.dart';

/// The signed-in employee's theme and box number style (IMP-Back docs/api/preferences.md), and the store's tablet theme
/// for when no one is signed in (docs/api/settings.md).
///
/// There is one for the whole app, like navigatorKey, because colors and box numbers are shown on almost every screen,
/// many of which have no Session. ImpApp listens and redraws every screen when it changes. It starts as the signed-out
/// look, takes the employee's choices after sign-in, and goes back to the signed-out look when they sign out, so the
/// PIN screen never shows the last employee's theme. The signed-out look is the dark version of the store's default
/// tablet theme ([AppTheme.dark]), Rift until the tablet hears otherwise. Rift's is [AppPalette.signedOut].
class Appearance extends ChangeNotifier {
  Preferences _preferences = Preferences.signedOut;

  // True from sign-out to the next apply. Kept apart from the preferences, since an employee who chose Rift and
  // short numbers has the same preferences as the signed-out look but gets the light Rift colors.
  bool _signedOut = true;

  // True while the Master sign-in is open over a signed-in employee's pages (see [useDark]).
  bool _dark = false;

  AppTheme _defaultTabletTheme = AppTheme.rift;

  /// The store's theme for the screens shown while no one is signed in.
  AppTheme get defaultTabletTheme => _defaultTabletTheme;

  Preferences get preferences => _preferences;
  AppTheme get theme => _preferences.theme;
  BoxNumberFormat get boxNumberFormat => _preferences.boxNumberFormat;

  /// Uses [preferences] from now on, and tells ImpApp to redraw if anything changed.
  void apply(Preferences preferences) {
    if (!_signedOut && !_dark && preferences == _preferences) return;
    _signedOut = false;
    _dark = false;
    _preferences = preferences;
    AppColors.use(preferences.theme.palette);
    notifyListeners();
  }

  /// Back to the signed-out look (the default tablet theme's dark colors and short box numbers), for the setup and
  /// sign-in screens.
  void reset() {
    if (_signedOut) return;
    _signedOut = true;
    _dark = false;
    _preferences = Preferences.signedOut;
    AppColors.use(_defaultTabletTheme.dark);
    notifyListeners();
  }

  /// Uses [theme] as the store's default tablet theme from now on. While no one is signed in the screen changes at
  /// once. A signed-in employee keeps their own theme, and the new one shows at the next sign-out.
  void useDefaultTabletTheme(AppTheme theme) {
    if (theme == _defaultTabletTheme) return;
    _defaultTabletTheme = theme;
    if (!_signedOut) return;
    AppColors.use(theme.dark);
    notifyListeners();
  }

  /// The dark version of the employee's theme ([AppTheme.dark]), for the Master sign-in that turns Master mode on,
  /// so it looks like the other sign-in screens in the employee's own colors. The pages under it are hidden while
  /// it is open, so they don't show the change. Does nothing while signed out, which is already dark.
  void useDark() {
    if (_signedOut || _dark) return;
    _dark = true;
    AppColors.use(theme.dark);
    notifyListeners();
  }

  /// Back to the employee's theme once the Master sign-in closes. If the employee was signed out meanwhile (idle
  /// sign-out), the signed-out look stays.
  void endDark() {
    if (!_dark) return;
    _dark = false;
    AppColors.use(theme.palette);
    notifyListeners();
  }
}

/// The one Appearance the app shares.
final appearance = Appearance();

/// Uses the store's default tablet theme as the server just sent it, and keeps it on the tablet, so the next start
/// shows it before the server answers. Every place the app hears it calls this: a new tablet's start-up (GET
/// /api/setup/status), each sign-in (GET /api/settings), and the Settings page.
Future<void> rememberDefaultTabletTheme(AppTheme theme, {TokenStore? tokens}) async {
  appearance.useDefaultTabletTheme(theme);
  await (tokens ?? TokenStore()).saveDefaultTabletTheme(theme.name);
}

/// A box number the way the signed-in employee chose to see it: `#12` or `#0012`.
/// Printed labels don't use this: they always show `#0012` (labelNumber in box_label.dart).
String boxNumber(int boxId) => appearance.boxNumberFormat.format(boxId);
