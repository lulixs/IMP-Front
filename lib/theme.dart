import 'package:flutter/material.dart';

/// The themes each employee can pick on the Settings page (IMP-Back docs/api/preferences.md). Core is the gray
/// look from the wireframes. Nord is the dark theme from the IMP Style Directions page. Rift (dark) is a
/// placeholder until the team designs it.
enum AppTheme {
  core('Core', AppPalette.core),
  nord('Nord', AppPalette.nord, logo: 'assets/images/logo_nord.png'),
  rift('Rift', AppPalette.rift);

  /// The name shown on the Settings page. The JSON value is [name], lowercase.
  final String label;
  final AppPalette palette;

  /// The logo image at the top of the sidebar, drawn at 3 times its 140 point width. Null shows the plain IMP
  /// box (Logo in common.dart).
  final String? logo;
  const AppTheme(this.label, this.palette, {this.logo});

  /// Core for anything the app doesn't know, so a newer server can't leave the app without colors.
  static AppTheme fromName(String? name) => values.firstWhere((t) => t.name == name, orElse: () => core);
}

/// One theme's colors. Every screen reads them through [AppColors].
class AppPalette {
  final Brightness brightness;
  final Color ink; // main text, icons, outlines of buttons and popups
  final Color onInk; // text and icons on an ink fill
  final Color ink2; // secondary text
  final Color ink3; // notes under fields, locked sidebar items
  final Color ink4; // example text inside empty fields
  final Color line; // card borders, dividers
  final Color field; // text field borders
  final Color page; // background behind the cards
  final Color panel; // setup and sign-in background, shaded rows, Unracked tag
  final Color sidebar; // sidebar
  final Color soft; // bottom bar
  final Color pressShade; // laid over a pressed button, a step darker than under it
  final Color card; // cards and popups
  final Color fieldFill; // inside text fields
  final Color accent; // selected sidebar item, main buttons, selected options, Racked tag
  final Color onAccent; // text and icons on accent
  final Color full; // "Full" part of the fullness bar
  final Color half; // "Half" part of the fullness bar
  final Color barEmpty; // "Empty" part of the fullness bar
  final Color barBorder; // fullness bar outline
  final Color alert; // stored too long tags
  final Color onAlert; // text on alert
  final Color error; // form errors under a field
  final Color onError; // text on error
  final Color danger; // Delete box text
  final Color dangerLine; // Delete box outline
  final Color button; // plain buttons on the Box page, like Unrack box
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
    required this.page,
    required this.panel,
    required this.sidebar,
    required this.soft,
    required this.pressShade,
    required this.card,
    required this.fieldFill,
    required this.accent,
    required this.onAccent,
    required this.full,
    required this.half,
    required this.barEmpty,
    required this.barBorder,
    required this.alert,
    required this.onAlert,
    required this.error,
    required this.onError,
    required this.danger,
    required this.dangerLine,
    required this.button,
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
    page: Color(0xFFFFFFFF),
    panel: Color(0xFFE6E6E6),
    sidebar: Color(0xFFE6E6E6),
    soft: Color(0xFFF3F3F3),
    pressShade: Color(0x26000000),
    card: Color(0xFFFFFFFF),
    fieldFill: Color(0xFFFFFFFF),
    accent: Color(0xFF222222),
    onAccent: Color(0xFFFFFFFF),
    full: Color(0xFF222222),
    half: Color(0xFFA8A8A8),
    barEmpty: Color(0xFFF4F4F4),
    barBorder: Color(0xFF9A9A9A),
    alert: Color(0xFF222222),
    onAlert: Color(0xFFFFFFFF),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    danger: Color(0xFF222222),
    dangerLine: Color(0xFF222222),
    button: Color(0xFFFFFFFF),
    avatar: Color(0xFFE3E3E3),
    avatarBorder: Color(0xFFB9B9B9),
    avatarText: Color(0xFF7A7A7A),
    note: Color(0xFFEFEFEF),
    noteBorder: Color(0xFFA9A9A9),
    overlay: Color(0x6B1E1E1E),
  );

  /// The Nord dark theme from the IMP Style Directions page: Nord's Polar Night grays for the surfaces,
  /// Snow Storm for text, Frost blues for anything selected, and a light red for alerts.
  static const nord = AppPalette(
    brightness: Brightness.dark,
    ink: Color(0xFFECEFF4),
    onInk: Color(0xFF2E3440),
    ink2: Color(0xFFC0C8D6),
    ink3: Color(0xFFADB5C4),
    ink4: Color(0xFF9AA3B5),
    line: Color(0xFF4C566A),
    field: Color(0xFF616E88),
    page: Color(0xFF2E3440),
    panel: Color(0xFF2E3440),
    sidebar: Color(0xFF222730), // a step darker than the page
    soft: Color(0xFF222730),
    pressShade: Color(0x4D000000), // 30% black
    card: Color(0xFF3B4252),
    fieldFill: Color(0xFF2E3440), // a step darker than the card
    accent: Color(0xFF81A1C1),
    onAccent: Color(0xFF2E3440),
    full: Color(0xFFA5BBD2),
    half: Color(0xFF5E81AC),
    barEmpty: Color(0xFF2E3440),
    barBorder: Color(0xFF4C566A),
    alert: Color(0xFFDC9299),
    onAlert: Color(0xFF2E3440),
    error: Color(0xFFDC9299),
    onError: Color(0xFF2E3440),
    danger: Color(0xFFE5AE96),
    dangerLine: Color(0xFFBF616A),
    button: Color(0xFF434C5E),
    avatar: Color(0xFF81A1C1),
    avatarBorder: Color(0xFF81A1C1),
    avatarText: Color(0xFF2E3440),
    note: Color(0xFF2E3440),
    noteBorder: Color(0xFF4C566A),
    overlay: Color(0x99000000),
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
    page: Color(0xFF2A2A2A),
    panel: Color(0xFF1B1B1B),
    sidebar: Color(0xFF1B1B1B),
    soft: Color(0xFF222222),
    pressShade: Color(0x4D000000),
    card: Color(0xFF2A2A2A),
    fieldFill: Color(0xFF2A2A2A),
    accent: Color(0xFFE8E8E8),
    onAccent: Color(0xFF1A1A1A),
    full: Color(0xFFE8E8E8),
    half: Color(0xFF8A8A8A),
    barEmpty: Color(0xFF3A3A3A),
    barBorder: Color(0xFF7A7A7A),
    alert: Color(0xFFE8E8E8),
    onAlert: Color(0xFF1A1A1A),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    danger: Color(0xFFE8E8E8),
    dangerLine: Color(0xFFE8E8E8),
    button: Color(0xFF2A2A2A),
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
  static Color get page => _palette.page;
  static Color get panel => _palette.panel;
  static Color get sidebar => _palette.sidebar;
  static Color get soft => _palette.soft;
  static Color get pressShade => _palette.pressShade;
  static Color get card => _palette.card;
  static Color get fieldFill => _palette.fieldFill;
  static Color get accent => _palette.accent;
  static Color get onAccent => _palette.onAccent;
  static Color get full => _palette.full;
  static Color get half => _palette.half;
  static Color get barEmpty => _palette.barEmpty;
  static Color get barBorder => _palette.barBorder;
  static Color get alert => _palette.alert;
  static Color get onAlert => _palette.onAlert;
  static Color get danger => _palette.danger;
  static Color get dangerLine => _palette.dangerLine;
  static Color get button => _palette.button;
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
      seedColor: p.accent,
      brightness: p.brightness,
      primary: p.accent,
      onPrimary: p.onAccent,
      surface: p.card,
      onSurface: p.ink,
      error: p.error,
      onError: p.onError,
    ),
    scaffoldBackgroundColor: p.page,
    canvasColor: p.card, // dropdown menus
    dividerColor: p.line,
    fontFamily: 'Inter',
    // The tablet's sizing everywhere. On a computer Flutter would make fields and buttons 8 shorter, so Chrome
    // would no longer match the tablet or the style page.
    visualDensity: VisualDensity.standard,
    // Sizes match the style page: 14 point body text with 1.3 line height, and no extra letter spacing
    // (Material adds some by default).
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 14, height: 1.3, letterSpacing: 0),
      bodyLarge: TextStyle(fontSize: 15, height: 1.3, letterSpacing: 0),
      labelLarge: TextStyle(fontSize: 14, height: 1.3, letterSpacing: 0),
      titleMedium: TextStyle(fontSize: 15, height: 1.3, letterSpacing: 0),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.fieldFill,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: TextStyle(color: p.ink4, fontStyle: FontStyle.italic),
      border: outline(p.field, 1.5),
      enabledBorder: outline(p.field, 1.5),
      focusedBorder: outline(p.accent, 2),
    ),
    // Pages switch with a hard cut, no slide or fade (see _NoTransition).
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _NoTransition(),
        TargetPlatform.iOS: _NoTransition(),
        TargetPlatform.linux: _NoTransition(),
        TargetPlatform.macOS: _NoTransition(),
        TargetPlatform.windows: _NoTransition(),
        TargetPlatform.fuchsia: _NoTransition(),
      },
    ),
    // Shelf level and fullness: 48 tall with corners of 10, and the picked option filled with the accent,
    // like the style page.
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        // A segmented button is as tall as its text plus this padding: 14 + 17 + 17 = 48.
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12, vertical: 17)),
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
        textStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w400),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.accent : p.fieldFill,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.onAccent : p.ink2,
        ),
        side: WidgetStatePropertyAll(BorderSide(color: p.line, width: 1.5)),
      ),
    ),
  );
}

/// A page change with no animation: the new page shows at once, and a page that is closing disappears at once.
/// Routes still run their usual 300 ms timer, so a closing page is hidden the moment its timer starts running
/// backward, instead of staying on screen until it ends. Offstage keeps its state, in case it is still needed.
class _NoTransition extends PageTransitionsBuilder {
  const _NoTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, page) => Offstage(offstage: animation.status == AnimationStatus.reverse, child: page),
      child: child,
    );
  }
}
