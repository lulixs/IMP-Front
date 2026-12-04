import 'package:flutter/foundation.dart';

import 'models/preferences.dart';
import 'theme.dart';

/// The signed-in employee's theme and box number style (IMP-Back docs/api/preferences.md).
///
/// There is one for the whole app, like navigatorKey, because colors and box numbers are shown on almost every
/// screen, many of which have no Session. ImpApp listens and redraws every screen when it changes. It starts as
/// the defaults, takes the employee's choices after sign-in, and goes back to the defaults when they sign out,
/// so the PIN screen never shows the last employee's theme.
class Appearance extends ChangeNotifier {
  Preferences _preferences = Preferences.defaults;

  Preferences get preferences => _preferences;
  AppTheme get theme => _preferences.theme;
  BoxNumberFormat get boxNumberFormat => _preferences.boxNumberFormat;

  /// Uses [preferences] from now on, and tells ImpApp to redraw if anything changed.
  void apply(Preferences preferences) {
    if (preferences == _preferences) return;
    _preferences = preferences;
    AppColors.use(preferences.theme.palette);
    notifyListeners();
  }

  /// Back to Core and short box numbers, for the sign-in screens.
  void reset() => apply(Preferences.defaults);
}

/// The one Appearance the app shares.
final appearance = Appearance();

/// A box number the way the signed-in employee chose to see it: `#12` or `#0012`.
/// Printed labels don't use this: they always show `#0012` (labelNumber in box_label.dart).
String boxNumber(int boxId) => appearance.boxNumberFormat.format(boxId);
