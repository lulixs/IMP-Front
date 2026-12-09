import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../models/audit_entry.dart';
import '../../session.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/pull_to_refresh.dart';
import 'audit_log_list.dart';

/// The Audit Log page (wireframe 14): who changed what, from which tablet, and whether Master mode was on.
/// Read only. Search, filters, and entry details are next goals.
class AuditLogScreen extends StatefulWidget {
  final ApiClient api;
  final Session session;

  const AuditLogScreen({super.key, required this.api, required this.session});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> with PullToRefreshState {
  static const _screen = 'Audit Log';

  /// Null until the first page arrives
  List<AuditEntry>? _entries;

  /// Sent as before to get the next older page. Null once there are no older entries.
  int? _nextBefore;

  bool _loading = false;
  String? _error;
  late bool _masterMode;

  /// Counts loads. Each reply is used only if no newer load started, and nothing was cleared, while it was on
  /// its way. Otherwise a late reply could bring back a cleared list, or add an old page to a new one.
  int _latest = 0;

  @override
  void initState() {
    super.initState();
    _masterMode = widget.session.masterMode;
    widget.session.addListener(_onSessionChanged);
    // Every call needs Master mode, so with it off the page waits until it's turned on
    if (_masterMode) _load();
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  /// Loads the first page when Master mode is turned on, and clears the list when it's turned off
  void _onSessionChanged() {
    final masterMode = widget.session.masterMode;
    if (masterMode == _masterMode) return;
    _masterMode = masterMode;
    if (masterMode) {
      _load();
    } else {
      // Any reply still on its way now belongs to an old load and is dropped
      _latest++;
      setState(() {
        _entries = null;
        _nextBefore = null;
        _error = null;
        _loading = false;
      });
    }
  }

  /// Loads the newest 50 entries, or with [more] the next 50 older ones, added to the end
  Future<void> _load({bool more = false}) async {
    if (_loading) return;
    if (more && _nextBefore == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final mine = ++_latest;
    // The next page starts below the last entry already shown
    final path = more ? '/api/audit-log?before=$_nextBefore' : '/api/audit-log';
    try {
      final json = await widget.api.get(path, screen: _screen) as Map<String, dynamic>;
      final page = AuditLogPage.fromJson(json);
      if (!mounted || mine != _latest) return;
      setState(() {
        _entries = more ? [..._entries!, ...page.entries] : page.entries;
        _nextBefore = page.nextBefore;
        _loading = false;
      });
    } on ApiException catch (e) {
      // A set code means ApiClient already opened another screen (D-168), so there is no sentence to show
      _failed(mine, e.code == null ? e.message : null);
    } catch (e) {
      // A reply in a shape the model can't read. Without this the loading wheel would never stop.
      debugPrint('Audit Log load failed: $e');
      _failed(mine, 'The audit log could not be read.');
    }
  }

  /// Pull to refresh: the newest 50 again, in place of everything loaded so far. An older page still on its way
  /// would make _load stop at once, so it is dropped (_load's new number makes its reply too old to use).
  Future<void> _refresh() {
    _loading = false;
    return _load();
  }

  void _failed(int mine, String? message) {
    if (!mounted || mine != _latest) return;
    setState(() {
      _loading = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      session: widget.session,
      active: Section.audit,
      child: ListenableBuilder(
        listenable: widget.session,
        builder: (context, _) => AuditLogList(
          entries: _entries,
          loading: _loading && !pulling,
          error: _error,
          masterMode: widget.session.masterMode,
          hasMore: _nextBefore != null,
          // Called when the list scrolls near its end
          onLoadMore: () => _load(more: true),
          // Before the first page, Retry loads it again. After, Retry loads the page that failed.
          onRetry: () => _load(more: _entries != null),
          onRefresh: () => pull(_refresh),
        ),
      ),
    );
  }
}