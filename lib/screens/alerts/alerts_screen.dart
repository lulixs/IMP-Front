import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../models/alert_list.dart';
import '../../models/box.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common.dart';
import '../../widgets/pull_to_refresh.dart';
import '../boxes/boxes_page.dart';
import '../boxes/open_box.dart';

/// The Alerts page (wireframe 09), opened by the bottom bar's Alerts button: every box stored too long, oldest first,
/// from `GET /api/alerts` (IMP-Back docs/api/alerts.md).
///
/// - Each load also sets the badge on the Alerts button, through the Session.
/// - Tapping a box opens it with openBox. The list loads again when the Box page closes, since a re-racked or
///   deleted box no longer raises an alert.
/// - If a reload fails, the boxes already shown stay, with the sentence above them.
class AlertsScreen extends StatefulWidget {
  final ApiClient api;

  /// The current sign-in, passed on to the AppShell. Its alertCount is the badge.
  final Session session;

  const AlertsScreen({super.key, required this.api, required this.session});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> with PullToRefreshState {
  AlertList? _alerts;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final json = await widget.api.get('/api/alerts', screen: 'Alerts');
      final alerts = AlertList.fromJson(json as Map<String, dynamic>);
      if (!mounted) return;
      widget.session.alertCount = alerts.boxes.length;
      setState(() {
        _alerts = alerts;
        _loading = false;
      });
    } on ApiException catch (e) {
      // A set code means ApiClient already opened another screen (D-168), so there is no sentence to show
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.code == null ? e.message : null;
      });
    } catch (e) {
      // A reply in a shape the models can't read. Without this the page would spin forever.
      debugPrint('Alerts load failed: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'The alerts could not be read.';
      });
    }
  }

  Future<void> _open(Box box) async {
    await openBox(context, box.id);
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      session: widget.session,
      active: Section.alerts,
      child: AlertsPage(
        alerts: _alerts,
        loading: _loading && !pulling,
        error: _error,
        onOpenBox: _open,
        onRetry: _load,
        onRefresh: () => pull(_load),
      ),
    );
  }
}

/// What the Alerts page shows. It never loads anything itself: AlertsScreen gives it the server's answer.
class AlertsPage extends StatelessWidget {
  /// Null until the first load arrives.
  final AlertList? alerts;

  /// True while a request is out. Shows a spinner the first time, and a thin bar over the boxes after that.
  final bool loading;

  /// The sentence to show when loading failed, with Try again.
  final String? error;

  final void Function(Box box) onOpenBox;
  final VoidCallback onRetry;

  /// Called by pull to refresh. The spinner shows until it finishes.
  final Future<void> Function() onRefresh;

  const AlertsPage({
    super.key,
    required this.alerts,
    required this.loading,
    required this.error,
    required this.onOpenBox,
    required this.onRetry,
    required this.onRefresh,
  });

  /// "7 boxes have been stored longer than 180 days", the store's alert threshold.
  static String subtitle(AlertList alerts) {
    final count = alerts.boxes.length;
    final days = alerts.alertThresholdDays;
    final longer = 'stored longer than $days ${days == 1 ? 'day' : 'days'}';
    if (count == 0) return 'No boxes have been $longer';
    return count == 1 ? '1 box has been $longer' : '$count boxes have been $longer';
  }

  @override
  Widget build(BuildContext context) {
    final list = alerts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Alerts', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(
                list == null ? '' : subtitle(list),
                style: TextStyle(fontSize: 14, color: AppColors.ink2),
              ),
            ],
          ),
        ),
        // A thin bar while the server answers, without clearing the boxes
        SizedBox(height: 3, child: loading && list != null ? const LinearProgressIndicator(minHeight: 3) : null),
        Expanded(child: PullToRefresh(onRefresh: onRefresh, child: _body(list))),
      ],
    );
  }

  Widget _body(AlertList? list) {
    if (list == null && loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        if (error != null) ...[
          ErrorBox(error!),
          Align(alignment: Alignment.centerLeft, child: SecondaryButton('Try again', expand: false, onPressed: onRetry)),
          const SizedBox(height: 14),
        ],
        if (list != null) ...[
          if (list.boxes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text('No boxes are stored too long.', style: TextStyle(fontSize: 15, color: AppColors.ink2)),
              ),
            ),
          for (final box in list.boxes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: BoxRow(box: box, onTap: () => onOpenBox(box)),
            ),
        ],
      ],
    );
  }
}
