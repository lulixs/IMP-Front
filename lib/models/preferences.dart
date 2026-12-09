import '../theme.dart';

/// How box numbers are shown on screen (IMP-Back docs/api/preferences.md). The JSON value is [name].
enum BoxNumberFormat {
  /// `#12`
  short('#1'),

  /// `#0012`, with zeros up to four digits. Box 12345 stays `#12345`.
  padded('#0001');

  /// An example shown on the Settings page.
  final String example;
  const BoxNumberFormat(this.example);

  String format(int boxId) => switch (this) {
        BoxNumberFormat.short => '#$boxId',
        BoxNumberFormat.padded => '#${boxId.toString().padLeft(4, '0')}',
      };

  /// Short for anything the app doesn't know.
  static BoxNumberFormat fromName(String? name) => values.firstWhere((f) => f.name == name, orElse: () => short);
}

/// The signed-in employee's own display choices, from GET /api/preferences.
class Preferences {
  final AppTheme theme;
  final BoxNumberFormat boxNumberFormat;

  const Preferences({required this.theme, required this.boxNumberFormat});

  /// What a new employee has (IMP-Back docs/api/preferences.md), and what the app uses for a signed-in employee
  /// whose preferences can't be loaded.
  static const defaults = Preferences(theme: AppTheme.rift, boxNumberFormat: BoxNumberFormat.short);

  /// What the app uses while no employee is signed in: first-time setup, tablet setup, the Master sign-in, and
  /// the PIN screen. Rift, the app's own look, since there is nobody's choice to follow. Its colors are the dark
  /// [AppPalette.signedOut], not the Rift theme an employee can pick (see Appearance).
  static const signedOut = Preferences(theme: AppTheme.rift, boxNumberFormat: BoxNumberFormat.short);

  /// A missing or unknown value falls back to its default, so a reply the app doesn't expect still leaves it usable.
  factory Preferences.fromJson(Map<String, dynamic> json) => Preferences(
        theme: AppTheme.fromName(json['theme'] as String?),
        boxNumberFormat: BoxNumberFormat.fromName(json['boxNumberFormat'] as String?),
      );

  Map<String, dynamic> toJson() => {'theme': theme.name, 'boxNumberFormat': boxNumberFormat.name};

  Preferences copyWith({AppTheme? theme, BoxNumberFormat? boxNumberFormat}) =>
      Preferences(theme: theme ?? this.theme, boxNumberFormat: boxNumberFormat ?? this.boxNumberFormat);

  @override
  bool operator ==(Object other) =>
      other is Preferences && other.theme == theme && other.boxNumberFormat == boxNumberFormat;

  @override
  int get hashCode => Object.hash(theme, boxNumberFormat);
}
