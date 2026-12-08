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
    test('Applying preferences changes the colors and box numbers, and reset puts back the signed-out look', () {
      appearance.apply(const Preferences(theme: AppTheme.nord, boxNumberFormat: BoxNumberFormat.padded));

      expect(AppColors.ink, AppPalette.nord.ink);
      expect(boxNumber(12), '#0012');

      appearance.reset();

      expect(appearance.preferences, Preferences.signedOut);
      expect(AppColors.ink, AppPalette.signedOut.ink);
      expect(AppColors.page, AppPalette.signedOut.sidebar, reason: 'the signed-out screens match the sidebar');
      expect(boxNumber(12), '#12');
    });

    test('An employee who chose Rift gets the light Rift colors, not the dark signed-out ones', () {
      appearance.reset();
      appearance.apply(Preferences.signedOut); // the same choices as the signed-out look: Rift and short numbers

      expect(AppColors.page, AppPalette.rift.page);
    });

    test('With no one signed in the app is Rift, and a new employee starts on Rift too', () {
      expect(Preferences.signedOut.theme, AppTheme.rift);
      expect(Preferences.defaults.theme, AppTheme.rift);
    });

    test('The themes are listed Rift, Nord, then Core, and an unknown name falls back to Rift', () {
      expect(AppTheme.values, [AppTheme.rift, AppTheme.nord, AppTheme.core]);
      expect(AppTheme.fromName('pink'), AppTheme.rift);
    });

    test('Tells listeners only when something changed', () {
      var calls = 0;
      void listener() => calls++;
      appearance.addListener(listener);
      addTearDown(() => appearance.removeListener(listener));

      appearance.reset();
      expect(calls, 0, reason: 'already signed out');

      appearance.apply(Preferences.defaults);
      expect(calls, 1);
      appearance.apply(Preferences.defaults);
      expect(calls, 1);

      appearance.apply(Preferences.defaults.copyWith(theme: AppTheme.nord));
      expect(calls, 2);
      appearance.reset();
      expect(calls, 3);
    });
  });
}
