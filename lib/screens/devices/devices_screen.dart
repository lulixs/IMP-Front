import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../models/device.dart';
import '../../session.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/pull_to_refresh.dart';
import 'devices_page.dart';

/// Signed-in Devices connected to the server (IMP-Back docs/api/devices.md).
///
/// - It loads `GET /api/devices` on start and whenever Master mode is turned on.
/// - The page is view only. Removing a tablet is planned for Spring 2027.
/// - The call needs Master mode. If it is turned off while this page is open, the list is cleared and a note says
///   to turn it on, the same as Deleted Items.
class DevicesScreen extends StatefulWidget {
  final ApiClient api;

  /// The current sign-in, passed on to the AppShell. Its Master mode decides whether the list loads.
  final Session session;

  const DevicesScreen({super.key, required this.api, required this.session});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> with PullToRefreshState {
  static const _screen = 'Devices';

  List<Device>? _devices;
  bool _loading = false;
  String? _error;

  /// Master mode as it was last seen, so the listener only acts when it actually changes.
  late bool _masterMode;

  @override
  void initState() {
    super.initState();
    _masterMode = widget.session.masterMode;
    widget.session.addListener(_onSessionChanged);
    if (_masterMode) _load();
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    final masterMode = widget.session.masterMode;
    if (masterMode == _masterMode) return;
    _masterMode = masterMode;
    if (masterMode) {
      _load();
    } else {
      setState(() {
        _devices = null;
        _error = null;
        _loading = false;
      });
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final json = await widget.api.get('/api/devices', screen: _screen) as Map<String, dynamic>;
      final devices = [for (final d in json['devices'] as List) Device.fromJson(d as Map<String, dynamic>)];
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _loading = false;
      });
    } on ApiException catch (e) {
      // A set code means ApiClient already opened another screen (D-168), so there is no sentence to show
      _failed(e.code == null ? e.message : null);
    } catch (e) {
      // A reply in a shape the model can't read. Without this the loading bar would never stop.
      debugPrint('Devices load failed: $e');
      _failed('The tablets could not be read.');
    }
  }

  void _failed(String? message) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      session: widget.session,
      active: Section.devices,
      // Redraws when Master mode is turned on or off
      child: ListenableBuilder(
        listenable: widget.session,
        builder: (context, _) => DevicesPage(
          devices: _devices,
          loading: _loading && !pulling,
          error: _error,
          masterMode: widget.session.masterMode,
          onRetry: _load,
          onRefresh: () => pull(_load),
        ),
      ),
    );
  }
}
