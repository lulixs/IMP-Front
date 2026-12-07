import 'package:flutter/material.dart';

/// The themes each employee can pick on the Settings page (IMP-Back docs/api/preferences.md). Each one is the light
/// version of a theme on the IMP Style Directions page: Core is Macchiato Core (Catppuccin Latte with toned down
/// mauves), Nord is Nord with Snow Storm pages, and Rift is built from the logo's colors. All three have a dark
/// sidebar and a light page. Their dark and darker versions come later.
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

/// The colors a theme fills the black and white logo template with (logo_r_bw.svg in the team's logo folder): the
/// portal's five bands from the rim inward, its core, and the R. Each theme uses one color family, dark at the rim to
/// brightest at the center, with the R matching the center.
class LogoColors {
  final Color band1, band2, band3, band4, band5, core, letters;
  const LogoColors(this.band1, this.band2, this.band3, this.band4, this.band5, this.core, this.letters);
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

  /// Macchiato Core, light: Catppuccin Latte's page with the mauves toned down to about half their saturation.
  static const core = AppPalette(
    brightness: Brightness.light,
    ink: Color(0xFF4C4F69),
    onInk: Color(0xFFEFF1F5),
    ink2: Color(0xFF5C5F77),
    ink3: Color(0xFF6C6F85),
    ink4: Color(0xFF9CA0B0),
    line: Color(0xFFDCE0E8),
    field: Color(0xFFCCD0DA),
    page: Color(0xFFEFF1F5),
    panel: Color(0xFFE6E9EF),
    sidebar: Color(0xFF24273A),
    sidebarInk: Color(0xFFCAD3F5),
    sidebarMuted: Color(0xFFA5ADCB),
    sidebarLine: Color(0xFF494D64),
    navOn: Color(0xFFC8B6E0),
    onNavOn: Color(0xFF181926),
    userCard: Color(0xFF363A4F),
    soft: Color(0xFFE6E9EF),
    barLine: Color(0xFFBCC0CC),
    pressShade: Color(0x261E2030),
    card: Color(0xFFFFFFFF),
    fieldFill: Color(0xFFFFFFFF),
    accent: Color(0xFF1E2030),
    onAccent: Color(0xFFCAD3F5),
    tag: Color(0xFF8358BC),
    onTag: Color(0xFFFFFFFF),
    full: Color(0xFF1E2030),
    onFull: Color(0xFFCAD3F5),
    half: Color(0xFF8358BC),
    onHalf: Color(0xFFFFFFFF),
    barEmpty: Color(0xFFEAE5F4),
    barBorder: Color(0xFFCCD0DA),
    alert: Color(0xFF9C294C),
    onAlert: Color(0xFFFFFFFF),
    error: Color(0xFF9C294C),
    onError: Color(0xFFFFFFFF),
    danger: Color(0xFFD20F39),
    dangerLine: Color(0xFFF0AEBC),
    button: Color(0xFFE6E9EF),
    avatar: Color(0xFFC8B6E0),
    avatarBorder: Color(0xFFC8B6E0),
    avatarText: Color(0xFF181926),
    note: Color(0xFFE6E9EF),
    noteBorder: Color(0xFFCCD0DA),
    overlay: Color(0x8024273A),
    logo: LogoColors(
      Color(0xFF363A4F), Color(0xFF6A548C), Color(0xFF8358BC), Color(0xFFAB8ED0),
      Color(0xFFC8B6E0), Color(0xFFF4F0F9), Color(0xFFF4F0F9),
    ),
  );

  /// Nord, light: Snow Storm pages, a Polar Night sidebar, Frost blues, and a deepened Aurora red for alerts.
  static const nord = AppPalette(
    brightness: Brightness.light,
    ink: Color(0xFF2E3440),
    onInk: Color(0xFFECEFF4),
    ink2: Color(0xFF4C566A),
    ink3: Color(0xFF5E6779),
    ink4: Color(0xFF8F98AA),
    line: Color(0xFFE5E9F0),
    field: Color(0xFFC9D1DE),
    page: Color(0xFFECEFF4),
    panel: Color(0xFFE5E9F0),
    sidebar: Color(0xFF3B4252),
    sidebarInk: Color(0xFFECEFF4),
    sidebarMuted: Color(0xFFC0C8D6),
    sidebarLine: Color(0xFF4C566A),
    navOn: Color(0xFF81A1C1),
    onNavOn: Color(0xFF2E3440),
    userCard: Color(0xFF434C5E),
    soft: Color(0xFFE5E9F0),
    barLine: Color(0xFFBCC6D6),
    pressShade: Color(0x262E3440),
    card: Color(0xFFFFFFFF),
    fieldFill: Color(0xFFFFFFFF),
    accent: Color(0xFF2E3440),
    onAccent: Color(0xFFECEFF4),
    tag: Color(0xFF81A1C1),
    onTag: Color(0xFF2E3440),
    full: Color(0xFF2E3440),
    onFull: Color(0xFFECEFF4),
    half: Color(0xFF5E81AC),
    onHalf: Color(0xFFFFFFFF),
    barEmpty: Color(0xFFD8DEE9),
    barBorder: Color(0xFFC9D1DE),
    alert: Color(0xFFA5424C),
    onAlert: Color(0xFFFFFFFF),
    error: Color(0xFFA5424C),
    onError: Color(0xFFFFFFFF),
    danger: Color(0xFFA5424C),
    dangerLine: Color(0xFFE2B4B9),
    button: Color(0xFFE5E9F0),
    avatar: Color(0xFF81A1C1),
    avatarBorder: Color(0xFF81A1C1),
    avatarText: Color(0xFF2E3440),
    note: Color(0xFFE5E9F0),
    noteBorder: Color(0xFFC9D1DE),
    overlay: Color(0x802E3440),
    logo: LogoColors(
      Color(0xFF434C5E), Color(0xFF5E81AC), Color(0xFF81A1C1), Color(0xFFA5BBD2),
      Color(0xFFC8D5E3), Color(0xFFFFFFFF), Color(0xFFFFFFFF),
    ),
  );

  /// Rift, light: the logo's colors. Navy text, crimson for the selected item, Half, and alerts, plum for Full,
  /// cream pages, and a midnight sidebar so the logo sits on it the way it was drawn.
  static const rift = AppPalette(
    brightness: Brightness.light,
    ink: Color(0xFF1B143B),
    onInk: Color(0xFFFFF9F2),
    ink2: Color(0xFF5E5670),
    ink3: Color(0xFF6E6680),
    ink4: Color(0xFFA39BB0),
    line: Color(0xFFEFE3D8),
    field: Color(0xFFE2D3C5),
    page: Color(0xFFFFF9F2),
    panel: Color(0xFFF7ECE2),
    sidebar: Color(0xFF130F25),
    sidebarInk: Color(0xFFFFF9F2),
    sidebarMuted: Color(0xFFB9B0D0),
    sidebarLine: Color(0xFF3A3160),
    navOn: Color(0xFFB7385A),
    onNavOn: Color(0xFFFFF9F2),
    userCard: Color(0xFF1B143B),
    soft: Color(0xFFF7ECE2),
    barLine: Color(0xFFD9C6B4),
    pressShade: Color(0x26130F25),
    card: Color(0xFFFFFFFF),
    fieldFill: Color(0xFFFFFFFF),
    accent: Color(0xFF1B143B),
    onAccent: Color(0xFFFFF9F2),
    tag: Color(0xFFB7385A),
    onTag: Color(0xFFFFF9F2),
    full: Color(0xFF55004D),
    onFull: Color(0xFFFFF9F2),
    half: Color(0xFFB7385A),
    onHalf: Color(0xFFFFFFFF),
    barEmpty: Color(0xFFFCE7D6),
    barBorder: Color(0xFFE2CDB9),
    alert: Color(0xFFB7385A),
    onAlert: Color(0xFFFFFFFF),
    error: Color(0xFFB7385A),
    onError: Color(0xFFFFFFFF),
    danger: Color(0xFFB7385A),
    dangerLine: Color(0xFFE9B9C5),
    button: Color(0xFFF7ECE2),
    avatar: Color(0xFFB7385A),
    avatarBorder: Color(0xFFB7385A),
    avatarText: Color(0xFFFFF9F2),
    note: Color(0xFFF7ECE2),
    noteBorder: Color(0xFFE2D3C5),
    overlay: Color(0x80130F25),
    logo: LogoColors(
      Color(0xFF1B143B), Color(0xFF55004D), Color(0xFFB7385A), Color(0xFFF0957E),
      Color(0xFFFFC79A), Color(0xFFFFF9F2), Color(0xFFFFF9F2),
    ),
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
