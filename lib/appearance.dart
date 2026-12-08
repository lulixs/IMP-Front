import 'package:flutter/foundation.dart';

import 'models/preferences.dart';
import 'theme.dart';

/// The signed-in employee's theme and box number style (IMP-Back docs/api/preferences.md).
///
/// There is one for the whole app, like navigatorKey, because colors and box numbers are shown on almost every
/// screen, many of which have no Session. ImpApp listens and redraws every screen when it changes. It starts as
/// the signed-out look (the dark Rift colors in [AppPalette.signedOut]), takes the employee's choices after
/// sign-in, and goes back to the signed-out look when they sign out, so the PIN screen never shows the last
/// employee's theme.
class Appearance extends ChangeNotifier {
  Preferences _preferences = Preferences.signedOut;

  // True from sign-out to the next apply. Kept apart from the preferences, since an employee who chose Rift and
  // short numbers has the same preferences as the signed-out look but gets the light Rift colors.
  bool _signedOut = true;

  Preferences get preferences => _preferences;
  AppTheme get theme => _preferences.theme;
  BoxNumberFormat get boxNumberFormat => _preferences.boxNumberFormat;

  /// Uses [preferences] from now on, and tells ImpApp to redraw if anything changed.
  void apply(Preferences preferences) {
    if (!_signedOut && preferences == _preferences) return;
    _signedOut = false;
    _preferences = preferences;
    AppColors.use(preferences.theme.palette);
    notifyListeners();
  }

  /// Back to the signed-out look (the dark Rift colors and short box numbers), for the setup and sign-in screens.
  void reset() {
    if (_signedOut) return;
    _signedOut = true;
    _preferences = Preferences.signedOut;
    AppColors.use(AppPalette.signedOut);
    notifyListeners();
  }
}

/// The one Appearance the app shares.
final appearance = Appearance();

/// A box number the way the signed-in employee chose to see it: `#12` or `#0012`.
/// Printed labels don't use this: they always show `#0012` (labelNumber in box_label.dart).
String boxNumber(int boxId) => appearance.boxNumberFormat.format(boxId);
