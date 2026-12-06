import 'package:flutter/material.dart';

/// The themes each employee can pick on the Settings page (IMP-Back docs/api/preferences.md). Core is the gray
/// look from the wireframes. Nord (purple) and Rift (dark) are placeholders until the team designs them.
enum AppTheme {
  core('Core', AppPalette.core),
  nord('Nord', AppPalette.nord),
  rift('Rift', AppPalette.rift);

  /// The name shown on the Settings page. The JSON value is [name], lowercase.
  final String label;
  final AppPalette palette;
  const AppTheme(this.label, this.palette);

  /// Core for anything the app doesn't know, so a newer server can't leave the app without colors.
  static AppTheme fromName(String? name) => values.firstWhere((t) => t.name == name, orElse: () => core);
}

/// One theme's colors. Every screen reads them through [AppColors].
class AppPalette {
  final Brightness brightness;
  final Color ink; // main text, dark fills
  final Color onInk; // text and icons on an ink fill
  final Color ink2; // secondary text
  final Color ink3; // notes under fields
  final Color ink4; // example text inside empty fields
  final Color line; // card borders
  final Color field; // text field borders
  final Color panel; // setup and sign-in background, sidebar
  final Color soft; // bottom bar
  final Color card; // cards
  final Color half; // "Half" part of the fullness bar
  final Color barEmpty; // "Empty" part of the fullness bar
  final Color barBorder; // fullness bar outline
  final Color avatar; // circle with an employee's initial
  final Color avatarBorder; // its outline
  final Color avatarText; // its letter
  final Color note; // the box behind a NoteBox
  final Color noteBorder; // its outline
  final Color overlay; // dims the screen behind a popup

  const AppPalette({
    required this.brightness,
    required this.ink,
    required this.onInk,
    required this.ink2,
    required this.ink3,
    required this.ink4,
    required this.line,
    required this.field,
    required this.panel,
    required this.soft,
    required this.card,
    required this.half,
    required this.barEmpty,
    required this.barBorder,
    required this.avatar,
    required this.avatarBorder,
    required this.avatarText,
    required this.note,
    required this.noteBorder,
    required this.overlay,
  });

  /// Grays from the wireframes, same values as the prototype's palette.
  static const core = AppPalette(
    brightness: Brightness.light,
    ink: Color(0xFF222222),
    onInk: Color(0xFFFFFFFF),
    ink2: Color(0xFF555555),
    ink3: Color(0xFF8A8A8A),
    ink4: Color(0xFFABABAB),
    line: Color(0xFFBDBDBD),
    field: Color(0xFF9D9D9D),
    panel: Color(0xFFE6E6E6),
    soft: Color(0xFFF3F3F3),
    card: Color(0xFFFFFFFF),
    half: Color(0xFFA8A8A8),
    barEmpty: Color(0xFFF4F4F4),
    barBorder: Color(0xFF9A9A9A),
    avatar: Color(0xFFE3E3E3),
    avatarBorder: Color(0xFFB9B9B9),
    avatarText: Color(0xFF7A7A7A),
    note: Color(0xFFEFEFEF),
    noteBorder: Color(0xFFA9A9A9),
    overlay: Color(0x6B1E1E1E),
  );

  /// Placeholder: a light theme in purples.
  static const nord = AppPalette(
    brightness: Brightness.light,
    ink: Color(0xFF3B1F66),
    onInk: Color(0xFFFFFFFF),
    ink2: Color(0xFF5B4780),
    ink3: Color(0xFF8A79A8),
    ink4: Color(0xFFB2A5C8),
    line: Color(0xFFCBBFE0),
    field: Color(0xFFA592C6),
    panel: Color(0xFFE9E1F6),
    soft: Color(0xFFF4EFFB),
    card: Color(0xFFFFFFFF),
    half: Color(0xFFAE97D6),
    barEmpty: Color(0xFFF3EEFA),
    barBorder: Color(0xFF9A85C2),
    avatar: Color(0xFFE4D9F4),
    avatarBorder: Color(0xFFB8A5D9),
    avatarText: Color(0xFF6C5894),
    note: Color(0xFFEFE8F8),
    noteBorder: Color(0xFFAE9BD0),
    overlay: Color(0x6B1F1233),
  );

  /// Placeholder: a dark theme. Ink is light here, so text stays readable on the dark cards.
  static const rift = AppPalette(
    brightness: Brightness.dark,
    ink: Color(0xFFE8E8E8),
    onInk: Color(0xFF1A1A1A),
    ink2: Color(0xFFB8B8B8),
    ink3: Color(0xFF8E8E8E),
    ink4: Color(0xFF6C6C6C),
    line: Color(0xFF444444),
    field: Color(0xFF6A6A6A),
    panel: Color(0xFF1B1B1B),
    soft: Color(0xFF222222),
    card: Color(0xFF2A2A2A),
    half: Color(0xFF8A8A8A),
    barEmpty: Color(0xFF3A3A3A),
    barBorder: Color(0xFF7A7A7A),
    avatar: Color(0xFF3A3A3A),
    avatarBorder: Color(0xFF5C5C5C),
    avatarText: Color(0xFFBDBDBD),
    note: Color(0xFF333333),
    noteBorder: Color(0xFF5C5C5C),
    overlay: Color(0xA6000000),
  );
}

/// The colors of the theme in use. They are getters, not constants, because the signed-in employee picks the
/// theme (see appearance.dart). ImpApp redraws every screen when it changes, so widgets read them in build.
class AppColors {
  static AppPalette _palette = AppPalette.core;

  /// Switches every color at once. Only Appearance calls this, and then tells ImpApp to redraw.
  static void use(AppPalette palette) => _palette = palette;

  static Color get ink => _palette.ink;
  static Color get onInk => _palette.onInk;
  static Color get ink2 => _palette.ink2;
  static Color get ink3 => _palette.ink3;
  static Color get ink4 => _palette.ink4;
  static Color get line => _palette.line;
  static Color get field => _palette.field;
  static Color get panel => _palette.panel;
  static Color get soft => _palette.soft;
  static Color get card => _palette.card;
  static Color get half => _palette.half;
  static Color get barEmpty => _palette.barEmpty;
  static Color get barBorder => _palette.barBorder;
  static Color get avatar => _palette.avatar;
  static Color get avatarBorder => _palette.avatarBorder;
  static Color get avatarText => _palette.avatarText;
  static Color get note => _palette.note;
  static Color get noteBorder => _palette.noteBorder;
  static Color get overlay => _palette.overlay;
}

/// The app's ThemeData for [theme], or for the theme in use.
ThemeData buildTheme([AppTheme? theme]) {
  final p = theme?.palette ?? AppColors._palette;
  OutlineInputBorder outline(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.ink,
      brightness: p.brightness,
      primary: p.ink,
      onPrimary: p.onInk,
      surface: p.card,
      onSurface: p.ink,
    ),
    fontFamily: 'Arial',
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: TextStyle(color: p.ink4, fontStyle: FontStyle.italic),
      border: outline(p.field, 1.5),
      enabledBorder: outline(p.field, 1.5),
      focusedBorder: outline(p.ink, 2),
    ),
  );
}
