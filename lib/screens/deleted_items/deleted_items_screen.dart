import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../appearance.dart';
import '../../models/box.dart';
import '../../session.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/pull_to_refresh.dart';
import 'deleted_items_page.dart';

/// Deleted Items connected to the server (IMP-Back docs/api/deleted-items.md).
///
/// - It loads `GET /api/deleted-boxes` on start, after every restore, and whenever Master mode is turned on.
/// - Restore sends `POST /api/deleted-boxes/{id}/restore`, then loads the list again. No question first: a restore
///   is undone by deleting the box again, so it doesn't need one.
/// - Every call here needs Master mode. If it is turned off while this page is open, the list is cleared and a
///   note says to turn it on, instead of showing boxes that can't be restored.
/// - Delete permanently (wireframe 13b) is a next goal, so it isn't here yet.
class DeletedItemsScreen extends StatefulWidget {
  final ApiClient api;

  /// The current sign-in, passed on to the AppShell. Its Master mode decides whether the list loads.
  final Session session;

  const DeletedItemsScreen({super.key, required this.api, required this.session});

  @override
  State<DeletedItemsScreen> createState() => _DeletedItemsScreenState();
}

class _DeletedItemsScreenState extends State<DeletedItemsScreen> with PullToRefreshState {
  static const _screen = 'Deleted Items';

  List<Box>? _boxes;
  bool _loading = false;
  String? _error;

  /// The box whose Restore is waiting on the server, so its button can't be tapped twice.
  int? _restoring;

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
        _boxes = null;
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
      final json = await widget.api.get('/api/deleted-boxes', screen: _screen) as Map<String, dynamic>;
      final boxes = [for (final b in json['boxes'] as List) Box.fromJson(b as Map<String, dynamic>)];
      if (!mounted) return;
      setState(() {
        _boxes = boxes;
        _loading = false;
      });
    } on ApiException catch (e) {
      // A set code means ApiClient already opened another screen (D-168), so there is no sentence to show
      _failed(e.code == null ? e.message : null);
    } catch (e) {
      // A reply in a shape the model can't read. Without this the loading bar would never stop.
      debugPrint('Deleted Items load failed: $e');
      _failed('The deleted boxes could not be read.');
    }
  }

  void _failed(String? message) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = message;
    });
  }

  void _say(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _restore(Box box) async {
    setState(() => _restoring = box.id);
    try {
      await widget.api.post('/api/deleted-boxes/${box.id}/restore', screen: _screen);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _restoring = null);
      if (e.code != null) return;
      // 404 (another tablet restored it just now) or 403 (Master mode ended on the server): say so, and show
      // the list as it is now
      _say(e.message);
      await _load();
      return;
    }
    if (!mounted) return;
    setState(() => _restoring = null);
    _say('Box ${boxNumber(box.id)} was restored.');
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      session: widget.session,
      active: Section.deleted,
      // Redraws when Master mode is turned on or off
      child: ListenableBuilder(
        listenable: widget.session,
        builder: (context, _) => DeletedItemsPage(
          boxes: _boxes,
          loading: _loading && !pulling,
          error: _error,
          masterMode: widget.session.masterMode,
          restoring: _restoring,
          onRestore: _restore,
          onRetry: _load,
          onRefresh: () => pull(_load),
        ),
      ),
    );
  }
}
