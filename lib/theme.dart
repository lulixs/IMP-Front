import 'package:flutter/material.dart';

/// The themes each employee can pick on the Settings page (IMP-Back docs/api/preferences.md). Each is built from
/// five colors, darkest to lightest, plus white, with tints and shades of those five for lines and quiet text, and red
/// only for Delete: Rift (the logo's colors, and the default), Nord (Nord), and Core (Macchiato mauves). All three
/// have a dark sidebar and a light page, and a dark version ([dark]) for the Master sign-in. Their full dark and
/// darker themes come later. The Settings page lists them in this order.
enum AppTheme {
  rift('Rift', AppPalette.rift, AppPalette.signedOut),
  nord('Nord', AppPalette.nord, AppPalette.nordDark),
  core('Core', AppPalette.core, AppPalette.coreDark);

  /// The name shown on the Settings page. The JSON value is [name], lowercase.
  final String label;
  final AppPalette palette;

  /// The theme turned dark, like the setup and sign-in screens: the darkest color as the page, and cards a step
  /// lighter. The Master sign-in uses it while an employee is signed in, so it matches the other sign-in screens
  /// in the employee's own colors. Rift's is the signed-out look.
  final AppPalette dark;
  const AppTheme(this.label, this.palette, this.dark);

  /// Rift, the default, for anything the app doesn't know, so a newer server can't leave the app without colors.
  static AppTheme fromName(String? name) => values.firstWhere((t) => t.name == name, orElse: () => rift);
}

/// The colors a theme fills the black and white logo templates with (IMP/3_Design/logo): the outline around the
/// portal and the letters, the portal's three bands from the rim inward, and the core, which is the portal's center
/// and the letters. They are the theme's five colors, darkest to lightest.
class LogoColors {
  final Color outline, band1, band2, band3, core;
  const LogoColors(this.outline, this.band1, this.band2, this.band3, this.core);
}

/// One theme's colors. Every screen reads them through [AppColors].
class AppPalette {
  final Brightness brightness;
  final Color ink; // main text, icons, outlines of buttons and popups
  final Color onInk; // text and icons on an ink fill
  final Color ink2; // secondary text
  final Color ink3; // notes under fields
  final Color ink4; // example text inside empty fields
  final Color line; // card borders, dividers
  final Color field; // text field borders
  final Color page; // background behind the cards
  final Color panel; // setup and sign-in background, shaded rows, Unracked tag
  final Color sidebar; // sidebar, dark in every theme
  final Color sidebarInk; // sidebar text and icons
  final Color sidebarMuted; // locked sidebar items, the MASTER PAGES label, Settings under the name
  final Color sidebarLine; // lines between sidebar items
  final Color navOn; // the selected sidebar item, and the Master tag when Master mode is on
  final Color onNavOn; // text and icons on navOn
  final Color userCard; // the name card at the bottom of the sidebar
  final Color soft; // bottom bar
  final Color barLine; // the bottom bar's top line and the lines between its buttons, a step darker than the bar
  final Color pressShade; // laid over a pressed bottom bar button
  final Color card; // cards and popups
  final Color fieldFill; // inside text fields
  final Color focus; // the border and cursor of the text field being typed in
  final Color accent; // main buttons, selected options, the + buttons
  final Color onAccent; // text and icons on accent
  final Color tag; // the Racked tag
  final Color onTag; // text on the Racked tag
  final Color full; // "Full" part of the fullness bar, and the Full pill on the Boxes list
  final Color onFull; // text on the Full pill
  final Color half; // "Half" part of the fullness bar, and the Half pill
  final Color onHalf; // text on the Half pill
  final Color barEmpty; // "Empty" part of the fullness bar, and the Empty pill (its text is ink)
  final Color barBorder; // outline of the fullness key and pills
  final Color alert; // stored too long tags
  final Color onAlert; // text on alert
  final Color error; // form errors under a field
  final Color onError; // text on error
  final Color danger; // Delete text
  final Color dangerLine; // Delete outline
  final Color button; // plain buttons on the Box page, like Unrack box
  final Color avatar; // circle with an employee's initial
  final Color avatarBorder; // its outline
  final Color avatarText; // its letter
  final Color note; // the box behind a NoteBox
  final Color noteBorder; // its outline
  final Color overlay; // dims the screen behind a popup
  final LogoColors logo;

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
    required this.sidebarInk,
    required this.sidebarMuted,
    required this.sidebarLine,
    required this.navOn,
    required this.onNavOn,
    required this.userCard,
    required this.soft,
    required this.barLine,
    required this.pressShade,
    required this.card,
    required this.fieldFill,
    required this.focus,
    required this.accent,
    required this.onAccent,
    required this.tag,
    required this.onTag,
    required this.full,
    required this.onFull,
    required this.half,
    required this.onHalf,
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
    required this.logo,
  });

  /// Core: Macchiato Core's five colors, mantle, deep mauve, mauve, lilac, and lavender white, with white cards.
  /// The page is the lightest color and the sidebar the darkest.
  static const core = AppPalette(
    brightness: Brightness.light,
    ink: Color(0xFF1E2030),
    onInk: Color(0xFFF4F0F9),
    ink2: Color(0xFF50515E),
    ink3: Color(0xFF6D6E78),
    ink4: Color(0xFF9A9BA2),
    line: Color(0xFFDFDBE5),
    field: Color(0xFFC9C6D1),
    page: Color(0xFFF4F0F9),
    panel: Color(0xFFE9E6EF),
    sidebar: Color(0xFF1E2030),
    sidebarInk: Color(0xFFF4F0F9),
    sidebarMuted: Color(0xFFA9A7B3),
    sidebarLine: Color(0xFF454554),
    navOn: Color(0xFF8358BC),
    onNavOn: Color(0xFFFFFFFF),
    userCard: Color(0xFF463A6E),
    soft: Color(0xFFE9E6EF),
    barLine: Color(0xFFD2CFD9),
    pressShade: Color(0x261E2030),
    card: Color(0xFFFFFFFF),
    fieldFill: Color(0xFFFFFFFF),
    focus: Color(0xFF1E2030),
    accent: Color(0xFF1E2030),
    onAccent: Color(0xFFF4F0F9),
    tag: Color(0xFF463A6E),
    onTag: Color(0xFFFFFFFF),
    full: Color(0xFF463A6E),
    onFull: Color(0xFFFFFFFF),
    half: Color(0xFFC8B6E0),
    onHalf: Color(0xFF1E2030),
    barEmpty: Color(0xFFE6DEF1),
    barBorder: Color(0xFFC9C6D1),
    alert: Color(0xFF8358BC),
    onAlert: Color(0xFFFFFFFF),
    error: Color(0xFF8358BC),
    onError: Color(0xFFFFFFFF),
    danger: Color(0xFFC62828),
    dangerLine: Color(0xFFE8A9A9),
    button: Color(0xFFE9E6EF),
    avatar: Color(0xFF8358BC),
    avatarBorder: Color(0xFF8358BC),
    avatarText: Color(0xFFFFFFFF),
    note: Color(0xFFE9E6EF),
    noteBorder: Color(0xFFD2CFD9),
    overlay: Color(0x801E2030),
    logo: LogoColors(Color(0xFF1E2030), Color(0xFF463A6E), Color(0xFF8358BC), Color(0xFFC8B6E0), Color(0xFFF4F0F9)),
  );

  /// Nord: five Nord colors, Polar Night nord0 and nord2, Frost nord10 and nord8, and Snow Storm nord6, with white
  /// cards. The page is the lightest color and the sidebar the darkest.
  static const nord = AppPalette(
    brightness: Brightness.light,
    ink: Color(0xFF2E3440),
    onInk: Color(0xFFECEFF4),
    ink2: Color(0xFF5C616A),
    ink3: Color(0xFF777B83),
    ink4: Color(0xFFA1A4A9),
    line: Color(0xFFD9DCE2),
    field: Color(0xFFC6CAD0),
    page: Color(0xFFECEFF4),
    panel: Color(0xFFE2E6EB),
    sidebar: Color(0xFF2E3440),
    sidebarInk: Color(0xFFECEFF4),
    sidebarMuted: Color(0xFFAAAEB5),
    sidebarLine: Color(0xFF505660),
    navOn: Color(0xFF5E81AC),
    onNavOn: Color(0xFFFFFFFF),
    userCard: Color(0xFF434C5E),
    soft: Color(0xFFE2E6EB),
    barLine: Color(0xFFCED1D7),
    pressShade: Color(0x262E3440),
    card: Color(0xFFFFFFFF),
    fieldFill: Color(0xFFFFFFFF),
    focus: Color(0xFF2E3440),
    accent: Color(0xFF2E3440),
    onAccent: Color(0xFFECEFF4),
    tag: Color(0xFF434C5E),
    onTag: Color(0xFFFFFFFF),
    full: Color(0xFF434C5E),
    onFull: Color(0xFFFFFFFF),
    half: Color(0xFF88C0D0),
    onHalf: Color(0xFF2E3440),
    barEmpty: Color(0xFFC9E3EA),
    barBorder: Color(0xFFC6CAD0),
    alert: Color(0xFF5E81AC),
    onAlert: Color(0xFFFFFFFF),
    error: Color(0xFF5E81AC),
    onError: Color(0xFFFFFFFF),
    danger: Color(0xFFC62828),
    dangerLine: Color(0xFFE8A9A9),
    button: Color(0xFFE2E6EB),
    avatar: Color(0xFF5E81AC),
    avatarBorder: Color(0xFF5E81AC),
    avatarText: Color(0xFFFFFFFF),
    note: Color(0xFFE2E6EB),
    noteBorder: Color(0xFFCED1D7),
    overlay: Color(0x802E3440),
    logo: LogoColors(Color(0xFF2E3440), Color(0xFF434C5E), Color(0xFF5E81AC), Color(0xFF88C0D0), Color(0xFFECEFF4)),
  );

  /// Rift: the logo's five colors, navy, plum, rose, tan, and cream, with white cards. The page is the cream and
  /// the sidebar the navy.
  static const rift = AppPalette(
    brightness: Brightness.light,
    ink: Color(0xFF171732),
    onInk: Color(0xFFF7E4D6),
    ink2: Color(0xFF4A4A5F),
    ink3: Color(0xFF68687A),
    ink4: Color(0xFF9797A3),
    line: Color(0xFFE1D0C6),
    field: Color(0xFFCABBB5),
    page: Color(0xFFF7E4D6),
    panel: Color(0xFFECDACE),
    sidebar: Color(0xFF171732),
    sidebarInk: Color(0xFFF7E4D6),
    sidebarMuted: Color(0xFFA99C9D),
    sidebarLine: Color(0xFF3F3C50),
    navOn: Color(0xFFAE3753),
    onNavOn: Color(0xFFFFFFFF),
    userCard: Color(0xFF441D43),
    soft: Color(0xFFECDACE),
    barLine: Color(0xFFD3C3BC),
    pressShade: Color(0x26171732),
    card: Color(0xFFFFFFFF),
    fieldFill: Color(0xFFFFFFFF),
    focus: Color(0xFF171732),
    accent: Color(0xFF171732),
    onAccent: Color(0xFFF7E4D6),
    tag: Color(0xFF441D43),
    onTag: Color(0xFFFFFFFF),
    full: Color(0xFF441D43),
    onFull: Color(0xFFFFFFFF),
    half: Color(0xFFAE3753),
    onHalf: Color(0xFFFFFFFF),
    barEmpty: Color(0xFFF3DAC7),
    barBorder: Color(0xFFCABBB5),
    alert: Color(0xFFAE3753),
    onAlert: Color(0xFFFFFFFF),
    error: Color(0xFFAE3753),
    onError: Color(0xFFFFFFFF),
    danger: Color(0xFFC62828),
    dangerLine: Color(0xFFE8A9A9),
    button: Color(0xFFECDACE),
    avatar: Color(0xFFAE3753),
    avatarBorder: Color(0xFFAE3753),
    avatarText: Color(0xFFFFFFFF),
    note: Color(0xFFECDACE),
    noteBorder: Color(0xFFD3C3BC),
    overlay: Color(0x80171732),
    logo: LogoColors(Color(0xFF171732), Color(0xFF441D43), Color(0xFFAE3753), Color(0xFFE5AD82), Color(0xFFF7E4D6)),
  );

  /// The setup and sign-in screens, while no employee is signed in: Rift's five colors turned dark, a navy page
  /// and cards a step lighter, so the signed-out part of the app matches the sidebar and the logo. Not a theme
  /// an employee can pick (it isn't in [AppTheme]). Appearance switches to it at sign-out and away at sign-in.
  static const signedOut = AppPalette(
    brightness: Brightness.dark,
    ink: Color(0xFFF7E4D6),
    onInk: Color(0xFF171732),
    ink2: Color(0xFFB8ABA8),
    ink3: Color(0xFF998E91),
    ink4: Color(0xFF756D77),
    line: Color(0xFF363449),
    field: Color(0xFF4D4859),
    page: Color(0xFF171732),
    panel: Color(0xFF171732),
    sidebar: Color(0xFF171732),
    sidebarInk: Color(0xFFF7E4D6),
    sidebarMuted: Color(0xFFA99C9D),
    sidebarLine: Color(0xFF3F3C50),
    navOn: Color(0xFFAE3753),
    onNavOn: Color(0xFFFFFFFF),
    userCard: Color(0xFF27253D),
    soft: Color(0xFF27253D),
    barLine: Color(0xFF3F3C50),
    pressShade: Color(0x26F7E4D6),
    card: Color(0xFF24233C),
    fieldFill: Color(0xFF171732),
    // the navy's hue, brighter, so it reads as focus and not as an error
    focus: Color(0xFF5E5ECC),
    accent: Color(0xFFAE3753),
    onAccent: Color(0xFFFFFFFF),
    tag: Color(0xFF441D43),
    onTag: Color(0xFFF7E4D6),
    full: Color(0xFF441D43),
    onFull: Color(0xFFF7E4D6),
    half: Color(0xFFE5AD82),
    onHalf: Color(0xFF171732),
    barEmpty: Color(0xFF39364B),
    barBorder: Color(0xFF565060),
    alert: Color(0xFFAE3753),
    onAlert: Color(0xFFFFFFFF),
    error: Color(0xFFE5AD82),
    onError: Color(0xFF171732),
    danger: Color(0xFFD76868),
    dangerLine: Color(0xFF80212C),
    button: Color(0xFF2D2C42),
    avatar: Color(0xFFAE3753),
    avatarBorder: Color(0xFFAE3753),
    avatarText: Color(0xFFFFFFFF),
    note: Color(0xFF29273F),
    noteBorder: Color(0xFF3F3C50),
    overlay: Color(0x99000000),
    logo: LogoColors(Color(0xFF171732), Color(0xFF441D43), Color(0xFFAE3753), Color(0xFFE5AD82), Color(0xFFF7E4D6)),
  );

  /// Nord's dark version, for the Master sign-in while a Nord employee is signed in: the same recipe as
  /// [signedOut], from Nord's five colors.
  static const nordDark = AppPalette(
    brightness: Brightness.dark,
    ink: Color(0xFFECEFF4),
    onInk: Color(0xFF2E3440),
    ink2: Color(0xFFB7BBC2),
    ink3: Color(0xFF9CA0A8),
    ink4: Color(0xFF7E838C),
    line: Color(0xFF494E59),
    field: Color(0xFF5C616B),
    page: Color(0xFF2E3440),
    panel: Color(0xFF2E3440),
    sidebar: Color(0xFF2E3440),
    sidebarInk: Color(0xFFECEFF4),
    sidebarMuted: Color(0xFFAAAEB5),
    sidebarLine: Color(0xFF505660),
    navOn: Color(0xFF5E81AC),
    onNavOn: Color(0xFFFFFFFF),
    userCard: Color(0xFF3B414D),
    soft: Color(0xFF3B414D),
    barLine: Color(0xFF505660),
    pressShade: Color(0x26ECEFF4),
    card: Color(0xFF393F4B),
    fieldFill: Color(0xFF2E3440),
    focus: Color(0xFF5E83CC),
    accent: Color(0xFF5E81AC),
    onAccent: Color(0xFFFFFFFF),
    tag: Color(0xFF434C5E),
    onTag: Color(0xFFECEFF4),
    full: Color(0xFF434C5E),
    onFull: Color(0xFFECEFF4),
    half: Color(0xFF88C0D0),
    onHalf: Color(0xFF2E3440),
    barEmpty: Color(0xFF4A505B),
    barBorder: Color(0xFF636872),
    alert: Color(0xFF5E81AC),
    onAlert: Color(0xFFFFFFFF),
    error: Color(0xFF88C0D0),
    onError: Color(0xFF2E3440),
    danger: Color(0xFFD76868),
    dangerLine: Color(0xFF80212C),
    button: Color(0xFF414752),
    avatar: Color(0xFF5E81AC),
    avatarBorder: Color(0xFF5E81AC),
    avatarText: Color(0xFFFFFFFF),
    note: Color(0xFF3D434E),
    noteBorder: Color(0xFF505660),
    overlay: Color(0x99000000),
    logo: LogoColors(Color(0xFF2E3440), Color(0xFF434C5E), Color(0xFF5E81AC), Color(0xFF88C0D0), Color(0xFFECEFF4)),
  );

  /// Core's dark version, for the Master sign-in while a Core employee is signed in: the same recipe as
  /// [signedOut], from Core's five colors.
  static const coreDark = AppPalette(
    brightness: Brightness.dark,
    ink: Color(0xFFF4F0F9),
    onInk: Color(0xFF1E2030),
    ink2: Color(0xFFB8B6C1),
    ink3: Color(0xFF9A99A5),
    ink4: Color(0xFF787784),
    line: Color(0xFF3C3D4C),
    field: Color(0xFF515260),
    page: Color(0xFF1E2030),
    panel: Color(0xFF1E2030),
    sidebar: Color(0xFF1E2030),
    sidebarInk: Color(0xFFF4F0F9),
    sidebarMuted: Color(0xFFA9A7B3),
    sidebarLine: Color(0xFF454554),
    navOn: Color(0xFF8358BC),
    onNavOn: Color(0xFFFFFFFF),
    userCard: Color(0xFF2D2F3E),
    soft: Color(0xFF2D2F3E),
    barLine: Color(0xFF454554),
    pressShade: Color(0x26F4F0F9),
    card: Color(0xFF2B2C3C),
    fieldFill: Color(0xFF1E2030),
    focus: Color(0xFF5E6ACC),
    accent: Color(0xFF8358BC),
    onAccent: Color(0xFFFFFFFF),
    tag: Color(0xFF463A6E),
    onTag: Color(0xFFF4F0F9),
    full: Color(0xFF463A6E),
    onFull: Color(0xFFF4F0F9),
    half: Color(0xFFC8B6E0),
    onHalf: Color(0xFF1E2030),
    barEmpty: Color(0xFF3E3F4E),
    barBorder: Color(0xFF5A5A68),
    alert: Color(0xFF8358BC),
    onAlert: Color(0xFFFFFFFF),
    error: Color(0xFFC8B6E0),
    onError: Color(0xFF1E2030),
    danger: Color(0xFFD76868),
    dangerLine: Color(0xFF80212C),
    button: Color(0xFF333544),
    avatar: Color(0xFF8358BC),
    avatarBorder: Color(0xFF8358BC),
    avatarText: Color(0xFFFFFFFF),
    note: Color(0xFF2F3140),
    noteBorder: Color(0xFF454554),
    overlay: Color(0x99000000),
    logo: LogoColors(Color(0xFF1E2030), Color(0xFF463A6E), Color(0xFF8358BC), Color(0xFFC8B6E0), Color(0xFFF4F0F9)),
  );
}

/// The colors of the theme in use. They are getters, not constants, because the signed-in employee picks the
/// theme (see appearance.dart). ImpApp redraws every screen when it changes, so widgets read them in build.
class AppColors {
  // The signed-out palette until someone signs in (see appearance.dart)
  static AppPalette _palette = AppPalette.signedOut;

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
  static Color get sidebarInk => _palette.sidebarInk;
  static Color get sidebarMuted => _palette.sidebarMuted;
  static Color get sidebarLine => _palette.sidebarLine;
  static Color get navOn => _palette.navOn;
  static Color get onNavOn => _palette.onNavOn;
  static Color get userCard => _palette.userCard;
  static Color get soft => _palette.soft;
  static Color get barLine => _palette.barLine;
  static Color get pressShade => _palette.pressShade;
  static Color get card => _palette.card;
  static Color get fieldFill => _palette.fieldFill;
  static Color get focus => _palette.focus;
  static Color get accent => _palette.accent;
  static Color get onAccent => _palette.onAccent;
  static Color get tag => _palette.tag;
  static Color get onTag => _palette.onTag;
  static Color get full => _palette.full;
  static Color get onFull => _palette.onFull;
  static Color get half => _palette.half;
  static Color get onHalf => _palette.onHalf;
  static Color get barEmpty => _palette.barEmpty;
  static Color get barBorder => _palette.barBorder;
  static Color get alert => _palette.alert;
  static Color get onAlert => _palette.onAlert;
  static Color get error => _palette.error;
  static Color get onError => _palette.onError;
  static Color get danger => _palette.danger;
  static Color get dangerLine => _palette.dangerLine;
  static Color get button => _palette.button;
  static Color get avatar => _palette.avatar;
  static Color get avatarBorder => _palette.avatarBorder;
  static Color get avatarText => _palette.avatarText;
  static Color get note => _palette.note;
  static Color get noteBorder => _palette.noteBorder;
  static Color get overlay => _palette.overlay;
  static LogoColors get logo => _palette.logo;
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
    // The cursor and selected text in fields use the focus color, like the field's border
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.focus,
      selectionColor: p.focus.withValues(alpha: 0.35),
      selectionHandleColor: p.focus,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.fieldFill,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: TextStyle(color: p.ink4, fontStyle: FontStyle.italic),
      border: outline(p.field, 1.5),
      enabledBorder: outline(p.field, 1.5),
      focusedBorder: outline(p.focus, 2),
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
        // A segmented button is as tall as its text plus this padding: 14 + 17 + 17 = 48, the same as a text field.
        // The text's line height is set to 1 below so it is exactly 14 tall. Without it Inter's own spacing makes
        // the line about 17, and the buttons stand 3 taller than the shelf letter field beside them.
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12, vertical: 17)),
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
        textStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(fontFamily: 'Inter', fontSize: 14, height: 1, fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w400),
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
