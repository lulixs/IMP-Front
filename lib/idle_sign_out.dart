import 'dart:async';

/// Signs the employee out when the tablet goes untouched for the store's idle sign-out time (D-152), so one
/// employee's changes are never logged under another's name when someone walks away signed in.
///
/// The time is `idleTimeoutMinutes` from `GET /api/settings` (IMP-Back docs/api/settings.md). ImpApp loads it at
/// every sign-in, and the Settings page passes on a new value as soon as it loads or saves one.
///
/// ImpApp reports every touch and key press with [touched], starts the timer when someone signs in, and calls
/// [check] when the app comes back to the screen: a tablet's timers stop while its screen is off, so the time is
/// always measured from the clock, never from how long the timer ran.
class IdleSignOut {
  /// The one ImpApp is using, so the Settings page can pass on a new time. Null when no ImpApp is running (tests of
  /// a single page).
  static IdleSignOut? instance;

  /// Used until the server's setting arrives, or if it can't be loaded. Matches the setting's default.
  static const defaultTimeout = Duration(minutes: 5);

  /// Signs the employee out. Called at most once per [start].
  final Future<void> Function() onIdle;

  /// The current time. Tests pass a clock they can move.
  final DateTime Function() _now;

  Duration _timeout = defaultTimeout;
  DateTime _lastActivity;
  Timer? _timer;

  IdleSignOut({required this.onIdle, DateTime Function()? now})
    : _now = now ?? DateTime.now,
      _lastActivity = (now ?? DateTime.now)();

  /// True between [start] and the sign-out or [stop].
  bool get running => _timer != null;

  Duration get timeout => _timeout;

  /// A new idle sign-out time. If the timer is running, it counts from the last touch with the new time.
  set timeout(Duration value) {
    _timeout = value;
    if (running) _schedule();
  }

  /// Someone signed in: count from now.
  void start() {
    _lastActivity = _now();
    _schedule();
  }

  /// Nobody is signed in any more.
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// A touch or key press. Only remembers the time, so it costs nothing on every pointer event. The timer
  /// notices when it next fires.
  void touched() {
    _lastActivity = _now();
  }

  /// Signs out now if the time has run out, for when the app comes back to the screen.
  void check() {
    if (running) _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final left = _lastActivity.add(_timeout).difference(_now());
    if (left <= Duration.zero) {
      _timer = null;
      onIdle();
      return;
    }
    // When it fires, someone may have touched the screen since, so it measures again rather than signing out
    _timer = Timer(left, _schedule);
  }
}
