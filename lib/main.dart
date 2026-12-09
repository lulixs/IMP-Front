import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'api/api_client.dart';
import 'api/api_exception.dart';
import 'api/api_scope.dart';
import 'api/auth_api.dart';
import 'api/settings_api.dart';
import 'api/token_store.dart';
import 'appearance.dart';
import 'idle_sign_out.dart';
import 'models/preferences.dart';
import 'screens/dashboard/dashboard_page.dart';
import 'screens/login/employee_login_page.dart';
import 'screens/login/master_login_page.dart';
import 'screens/setup/first_setup_flow.dart';
import 'session.dart';
import 'startup.dart';
import 'theme.dart';
import 'widgets/app_shell.dart';

void main() => runApp(const ImpApp());

/// Debug only: skips start-up routing and opens this screen. Only the debug entry points in lib/dev*.dart set it.
enum StartScreen { setup, login }

class ImpApp extends StatefulWidget {
  /// Null runs start-up routing (see startup.dart), which picks the screen from the saved tokens.
  final StartScreen? start;

  /// The HTTP client every request goes through. Tests give a fake one so nothing reaches a real server.
  final http.Client? client;

  /// The current time, for idle sign-out. Tests give a clock they can move, since their timers run on a fake clock
  /// that DateTime.now doesn't follow.
  final DateTime Function()? now;

  const ImpApp({super.key, this.start, this.client, this.now});

  @override
  State<ImpApp> createState() => _ImpAppState();
}

class _ImpAppState extends State<ImpApp> with WidgetsBindingObserver {
  final _tokens = TokenStore();

  /// The one ApiClient the whole app shares, so every request reports token problems to the same place.
  late final _api = ApiClient(client: widget.client, tokens: _tokens, onTokenProblem: _onTokenProblem);
  late final _auth = AuthApi(_api, tokens: _tokens);
  late final _settings = SettingsApi(_api);

  /// Signs the employee out after the store's idle sign-out time with no touch or key press (D-152).
  late final _idle = IdleSignOut(onIdle: _signOutIdle, now: widget.now);

  /// The employee signed in now, for idle sign-out. Set when their dashboard opens.
  Session? _session;

  @override
  void initState() {
    super.initState();
    appearance.addListener(_onAppearanceChanged);
    IdleSignOut.instance = _idle;
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    appearance.removeListener(_onAppearanceChanged);
    _idle.stop();
    if (IdleSignOut.instance == _idle) IdleSignOut.instance = null;
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  /// A tablet's timers stop while its screen is off, so coming back checks whether the idle time ran out meanwhile.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _idle.check();
  }

  /// A key press on a keyboard counts as activity. Returns false, so the key still reaches the screen.
  bool _onKey(KeyEvent event) {
    _idle.touched();
    return false;
  }

  /// The tablet went untouched for the idle sign-out time: sign the employee out the way Switch user does
  /// (session.signOut(), then AppShell.switchUserRoute). Anything they hadn't saved is lost, which is the point:
  /// nobody else can carry on as them.
  Future<void> _signOutIdle() async {
    final session = _session;
    // Nobody is signed in any more (Switch user, or the session ended), so there is no one to sign out.
    if (session == null || await _tokens.readSessionToken() == null) return;
    try {
      await session.signOut();
    } on ApiException catch (e) {
      // A code means ApiClient has already opened employee sign-in.
      if (e.code != null) return;
      // The server couldn't be reached. Forget the session on this tablet anyway. The server lets the next
      // sign-in replace it.
      await _tokens.deleteSessionToken();
    }
    _session = null;
    appearance.reset();
    navigatorKey.currentState?.pushNamedAndRemoveUntil(AppShell.switchUserRoute, (_) => false);
  }

  /// The employee picked another theme or box number style, or signed in or out. Colors and box numbers are read
  /// straight from AppColors and appearance, not through an InheritedWidget, so every screen is marked to redraw,
  /// including const widgets and the pages under the current one, which a plain setState would skip.
  void _onAppearanceChanged() {
    setState(() {});
    void redraw(Element element) {
      element.markNeedsBuild();
      element.visitChildren(redraw);
    }

    (context as Element).visitChildren(redraw);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IMP',
      navigatorKey: navigatorKey,
      // Lets the dashboard know when someone comes back to it, so it reloads its counts
      navigatorObservers: [routeObserver],
      debugShowCheckedModeBanner: false,
      // The colors in use: the signed-out palette, or the signed-in employee's theme
      theme: buildTheme(),
      // A new theme shows at once. Flutter's usual fade between themes lags on the tablet.
      themeAnimationDuration: Duration.zero,
      // Every screen can reach the shared ApiClient, for helpers like openBox. Every touch anywhere counts as
      // activity for idle sign-out. translucent lets the touch carry on to the screen underneath.
      builder: (context, child) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _idle.touched(),
        onPointerSignal: (_) => _idle.touched(),
        child: ApiScope(api: _api, child: child!),
      ),
      routes: {AppShell.switchUserRoute: (_) => _employeeSignIn()},
      home: switch (widget.start) {
        null => _startPage(),
        StartScreen.setup => _firstSetup(),
        StartScreen.login => _signBackIn(),
      },
    );
  }

  /// Decides the start screen from the saved tokens, with a spinner meanwhile, then opens it.
  Widget _startPage() => StartPage(decide: () => decideStart(_tokens, _auth), onDecided: _open);

  /// Opens the screen decideStart picked.
  void _open(Start start) {
    switch (start) {
      case Start.firstSetup:
        openFresh(_firstSetup());
      case Start.tabletSetup:
        openFresh(_tabletSetup());
      case Start.employeeSignIn:
        openFresh(_employeeSignIn());
      case Start.dashboard:
        _openSavedDashboard();
    }
  }

  /// ApiClient calls this after clearing the tokens for one of the four codes in IMP-Back docs/api/README.md.
  void _onTokenProblem(String code) {
    // Every one of these ends on a sign-in or setup screen, which shows the default theme and has nobody to sign out.
    appearance.reset();
    _idle.stop();
    _session = null;
    switch (code) {
      case 'sessionEnded':
        openFresh(_employeeSignIn());
      case 'deviceExpired':
        openFresh(_signBackIn());
      // The device token is gone, so start-up asks the server whether the store still exists: tablet setup if
      // it does, first-time setup if the database was wiped.
      case 'deviceNotSetUp' || 'deviceRemoved':
        openFresh(_startPage());
    }
  }

  /// First-time setup. Confirming saves the store on the server, and AuthApi.setUp saves both tokens and the
  /// employee, so a restart opens the dashboard.
  Widget _firstSetup() {
    return FirstSetupFlow(
      onFinished: (data) async {
        try {
          final result = await _auth.setUp(
            data.masterEmail,
            data.masterPassword,
            data.tabletName,
            data.employeeName,
            data.employeePin,
          );
          final preferences = await _startSession();
          if (preferences != null) {
            final session = Session(employeeId: result.employee.id, employeeName: result.employee.name, auth: _auth);
            _openDashboard(session, preferences);
          }
          return null; // it worked, return no error message
        } on ApiException catch (e) {
          return e.message; // did not work, return error message
        }
      },
    );
  }

  /// Setting up a tablet the store doesn't know yet, then employee sign-in.
  Widget _tabletSetup() {
    return MasterLoginPage(
      mode: MasterLoginMode.newTablet,
      onSignIn: (email, password, tabletName) async {
        try {
          await _auth.addTablet(tabletName!, email, password);
          openFresh(_employeeSignIn());
          return null; // success
        } on ApiException catch (e) {
          return e.message;
        }
      },
    );
  }

  /// Signing the tablet back in after its device token expired, then employee sign-in.
  Widget _signBackIn() {
    return MasterLoginPage(
      mode: MasterLoginMode.signIn,
      onSignIn: (email, password, _) async {
        try {
          await _auth.renewTablet(email, password);
          openFresh(_employeeSignIn());
          return null; // success
        } on ApiException catch (e) {
          return e.message;
        }
      },
    );
  }

  /// Employee sign-in on its own: the PIN screen, with no Back button. Also where Switch user lands.
  Widget _employeeSignIn() {
    return EmployeeLoginPage(
      loadEmployees: _auth.activeEmployees,
      showBack: false,
      onSignIn: (employeeId, pin) async {
        try {
          final result = await _auth.signIn(employeeId, pin);
          final preferences = await _startSession();
          if (preferences != null) {
            final session = Session(employeeId: result.employee.id, employeeName: result.employee.name, auth: _auth);
            _openDashboard(session, preferences);
          }
          return null;
        } on ApiException catch (e) {
          return e.message;
        }
      },
    );
  }

  /// Gets the app ready for the employee who just signed in, before their dashboard opens:
  /// - their theme and box number style (GET /api/preferences). If they can't be loaded, the app carries on with
  ///   the defaults: it still works, just not in their colors.
  /// - the store's idle sign-out time (GET /api/settings), then starts the idle timer. If the time can't be
  ///   loaded, the timer uses 5 minutes, the setting's default. The same reply brings the store's default tablet theme.
  /// Completes with the preferences for [_openDashboard], which applies them as the dashboard opens. Applying
  /// them here would turn the sign-in screen to the employee's light colors while the settings load. Null only
  /// when a reply had a token code, which means ApiClient has already opened another screen, so the caller stops
  /// there.
  Future<Preferences?> _startSession() async {
    Preferences preferences;
    try {
      preferences = await _settings.preferences();
    } on ApiException catch (e) {
      if (e.code != null) return null;
      // Signed in now, so leave the signed-out look for a new employee's defaults
      preferences = Preferences.defaults;
    }
    try {
      final settings = await _settings.settings();
      _idle.timeout = Duration(minutes: settings.idleTimeoutMinutes);
      // Changed on another tablet, perhaps. The sign-in screens use it once this employee signs out
      await rememberDefaultTabletTheme(settings.defaultTabletTheme, tokens: _tokens);
    } on ApiException catch (e) {
      if (e.code != null) return null;
    }
    _idle.start();
    return preferences;
  }

  /// Opens the dashboard for a new sign-in, with nothing behind it, in the employee's theme. The theme changes in
  /// the same frame the dashboard covers the screen, so the sign-in screen is never seen in the light colors.
  void _openDashboard(Session session, Preferences preferences) {
    _session = session;
    appearance.apply(preferences);
    openFresh(DashboardPage(api: _api, session: session));
  }

  /// Both tokens are saved: tell the server Master mode is off and load the saved employee's preferences, then
  /// open the dashboard as that employee, with Master mode off. The start spinner stays up meanwhile, so the
  /// dashboard first shows in their theme, as it does after sign-in.
  Future<void> _openSavedDashboard() async {
    final employee = await _tokens.readEmployee();
    // A session token with no saved employee can't fill the sidebar, so sign in again.
    if (employee == null) {
      await _tokens.deleteSessionToken();
      openFresh(_employeeSignIn());
      return;
    }
    try {
      await _auth.masterModeOff();
    } on ApiException catch (e) {
      // If the server can't be reached to agree, the app carries on with Master mode off. If the session ended,
      // ApiClient has opened employee sign-in, so there is no dashboard to open.
      if (e.code != null) return;
    }
    final preferences = await _startSession();
    if (preferences != null) {
      _openDashboard(Session(employeeId: employee.id, employeeName: employee.name, auth: _auth), preferences);
    }
  }
}
