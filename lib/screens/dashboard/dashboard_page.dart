import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../models/dashboard.dart';
import '../../session.dart';
import '../../startup.dart';
import '../../theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common.dart';
import 'dashboard_view.dart';

// Dashboard Screen
//
// Loads GET /api/dashboard when it opens. It loads again (bug #9):
// - when the employee comes back to it from another screen, like after deleting a box from Scan
// - when the employee pulls down on it, for changes made on another tablet
// Each load also sets the Alerts badge, from the categories' stored-too-long counts.
// During a reload the current numbers stay on screen. If a reload fails, they stay too, and the server's
// sentence shows at the bottom of the screen.
class DashboardPage extends StatefulWidget {
  final ApiClient? api;

  /// The current sign-in, passed on to the AppShell.
  final Session session;

  const DashboardPage({super.key, this.api, required this.session});

  // Creates State object that holds the page's changing widgets
  @override
  State<DashboardPage> createState() {
    return _DashboardPageState();
  }
}

// Holds ApiClient, the latest DashboardData, and whether it is loading.
// RouteAware lets routeObserver call didPopNext when a screen on top of this one closes.
class _DashboardPageState extends State<DashboardPage> with RouteAware {
  late final ApiClient _activeApi; // api that is being used throughout the whole process

  DashboardData? _data; // the latest numbers, null until the first load works
  String? _error; // why the first load failed, shown instead of the cards
  bool _loading = true; // only true for the first load (the spinner)

  ModalRoute<void>? _route; // the route this page is on, so it can stop listening in dispose

  @override
  void initState() {
    super.initState();
    _activeApi = widget.api ?? ApiClient();
    _firstLoad();
  }

  // Starts listening once the page knows which route it is on
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && route != _route) {
      if (_route != null) routeObserver.unsubscribe(this);
      _route = route;
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  // The screen on top of the dashboard closed (a box page, the scanner), so the counts may have changed
  @override
  void didPopNext() {
    _reload();
  }

  // Fetches the DashboardData using GET method for Map
  // Uses fromJson to translate Map into DashboardData
  Future<DashboardData> _fetch() async {
    final json = await _activeApi.get('/api/dashboard', screen: 'Dashboard');
    return DashboardData.fromJson(json as Map<String, dynamic>);
  }

  // The first load, and Try again after it failed: spinner, then the cards or the error view
  Future<void> _firstLoad() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _fetch();
      if (!mounted) return;
      widget.session.alertCount = data.storedTooLongCount;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (error) {
      debugPrint('Dashboard load failed: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is ApiException ? error.message : 'The dashboard data could not be read.';
      });
    }
  }

  // Coming back and pull to refresh: the current numbers stay until the new ones arrive
  Future<void> _reload() async {
    // Nothing on screen yet (the first load failed or is still going), so use the normal load
    if (_data == null) {
      if (!_loading) await _firstLoad();
      return;
    }
    try {
      final data = await _fetch();
      if (!mounted) return;
      widget.session.alertCount = data.storedTooLongCount;
      setState(() => _data = data);
    } catch (error) {
      debugPrint('Dashboard reload failed: $error');
      if (!mounted) return;
      // A set code means ApiClient already opened another screen (D-168), so there is nothing to say here
      if (error is ApiException && error.code != null) return;
      final message = error is ApiException ? error.message : 'The dashboard data could not be read.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final Widget body;
    if (data != null) {
      // Pull down to load the numbers again. Mouse dragging is allowed too, so it also works in Chrome.
      body = ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.trackpad},
        ),
        child: RefreshIndicator(onRefresh: _reload, child: DashboardView(data: data)),
      );
    } else if (_loading) {
      // Waiting for the server (spinning circle)
      body = const Center(child: CircularProgressIndicator());
    } else {
      // Something went wrong the first time
      body = _LoadError(message: _error ?? 'The dashboard data could not be read.', onRetry: _firstLoad);
    }
    return AppShell(session: widget.session, active: Section.dashboard, child: body);
  }
}

// Shown when dashboard can't load: what went wrong and try again button
class _LoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_outlined,
                size: 40,
                color: AppColors.ink3,
              ),
              const SizedBox(height: 12),
              const Text(
                "Couldn't load the dashboard",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: AppColors.ink2),
              ),
              // Try again button, when pressed runs _retry
              const SizedBox(height: 18),
              PrimaryButton('Try again', onPressed: onRetry),
            ],
          ),
        ),
      ),
    );
  }
}
