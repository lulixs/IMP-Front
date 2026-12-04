import 'package:flutter_test/flutter_test.dart';
import 'package:imp_app/appearance.dart';
import 'package:imp_app/models/preferences.dart';
import 'package:imp_app/theme.dart';

void main() {
  tearDown(appearance.reset);

  group('BoxNumberFormat', () {
    test('Short writes the number as it is', () {
      expect(BoxNumberFormat.short.format(12), '#12');
      expect(BoxNumberFormat.short.format(6744), '#6744');
    });

    test('Padded adds zeros up to four digits, and never cuts a longer number', () {
      expect(BoxNumberFormat.padded.format(1), '#0001');
      expect(BoxNumberFormat.padded.format(12), '#0012');
      expect(BoxNumberFormat.padded.format(12345), '#12345');
    });
  });

  group('Preferences.fromJson', () {
    test('Reads the shape from preferences.md', () {
      final preferences = Preferences.fromJson({'theme': 'rift', 'boxNumberFormat': 'padded'});

      expect(preferences.theme, AppTheme.rift);
      expect(preferences.boxNumberFormat, BoxNumberFormat.padded);
    });

    test('A missing or unknown value falls back to its default', () {
      expect(Preferences.fromJson({}), Preferences.defaults);
      expect(Preferences.fromJson({'theme': 'pink', 'boxNumberFormat': 'long'}), Preferences.defaults);
    });

    test('toJson sends the lowercase names', () {
      const preferences = Preferences(theme: AppTheme.nord, boxNumberFormat: BoxNumberFormat.short);

      expect(preferences.toJson(), {'theme': 'nord', 'boxNumberFormat': 'short'});
    });
  });

  group('Appearance', () {
    test('Applying preferences changes the colors and box numbers, and reset puts back the defaults', () {
      appearance.apply(const Preferences(theme: AppTheme.rift, boxNumberFormat: BoxNumberFormat.padded));

      expect(AppColors.ink, AppPalette.rift.ink);
      expect(boxNumber(12), '#0012');

      appearance.reset();

      expect(AppColors.ink, AppPalette.core.ink);
      expect(boxNumber(12), '#12');
    });

    test('Tells listeners only when something changed', () {
      var calls = 0;
      void listener() => calls++;
      appearance.addListener(listener);
      addTearDown(() => appearance.removeListener(listener));

      appearance.apply(Preferences.defaults);
      expect(calls, 0);

      appearance.apply(Preferences.defaults.copyWith(theme: AppTheme.nord));
      expect(calls, 1);
    });
  });
}
