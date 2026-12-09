import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../models/building_list_item.dart';
import '../../session.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/pull_to_refresh.dart';
import '../../widgets/boxes_in_the_way.dart';
import '../../widgets/common.dart';
import 'buildings_page.dart';

/// Building Management connected to the server (IMP-Back docs/api/buildings.md).
///
/// - On start, and after every add or remove, it loads `GET /api/buildings`.
/// - The + button opens the Add building popup (11b), which sends `POST /api/buildings`.
/// - Remove loads the list again to get fresh box counts. An empty building is asked about first (11c), then
///   `DELETE /api/buildings/{id}` is sent. For one that boxes still use, the DELETE goes straight out, and the
///   server's 409 lists the boxes in the way in the "cannot be removed" popup (11a).
/// - Adding and removing need Master mode. If it is turned off while this page is open, + and Remove disappear.
class BuildingsScreen extends StatefulWidget {
  final ApiClient api;

  /// The current sign-in, passed on to the AppShell. Its Master mode decides whether + and Remove show.
  final Session session;

  const BuildingsScreen({super.key, required this.api, required this.session});

  @override
  State<BuildingsScreen> createState() => _BuildingsScreenState();
}

class _BuildingsScreenState extends State<BuildingsScreen> with PullToRefreshState {
  static const _screen = 'Buildings';

  List<BuildingListItem>? _buildings;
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
      final json = await widget.api.get('/api/buildings', screen: _screen) as Map<String, dynamic>;
      final buildings = [
        for (final b in json['buildings'] as List) BuildingListItem.fromJson(b as Map<String, dynamic>),
      ];
      if (!mounted) return;
      setState(() {
        _buildings = buildings;
        _loading = false;
      });
    } on ApiException catch (e) {
      // A set code means ApiClient already opened another screen (D-168), so there is no sentence to show
      _failed(e.code == null ? e.message : null);
    } catch (e) {
      // A reply in a shape the model can't read. Without this the loading bar would never stop.
      debugPrint('Buildings load failed: $e');
      _failed('The buildings could not be read.');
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

  Future<void> _add() async {
    final name = await showAddBuildingPopup(
      context,
      save: (name) => widget.api.post('/api/buildings', screen: _screen, body: {'name': name}),
    );
    if (name == null || !mounted) return; // Cancelled
    _say('$name was added.');
    await _load();
  }

  Future<void> _remove(BuildingListItem building) async {
    // Master mode only: the same popup and Master sign-in as the sidebar, then carry on with the removal
    if (!await askToTurnOnMasterMode(context, widget.session) || !mounted) return;

    // The counts on screen may be old (another tablet may have moved boxes), so load the list again first.
    await _load();
    if (!mounted || _error != null) return; // The load failed, and the page already shows why
    final current = _buildings?.where((b) => b.id == building.id).firstOrNull;
    if (current == null) {
      // Someone else removed it. The list on screen already shows that.
      _say("This building doesn't exist.");
      return;
    }

    // Boxes still use it, so the server will refuse. Asking "Remove it?" first would suggest it can be removed,
    // so this goes straight to the server, whose 409 lists the boxes in the way (wireframe 11a).
    // An empty building gets the question first (wireframe 11c), so nothing is ever removed without asking.
    if (current.activeBoxCount + current.deletedBoxCount == 0) {
      final confirmed = await showConfirmPopup(
        context,
        title: 'Remove ${current.name}?',
        message: 'No boxes use this building. Removing it is permanent and cannot be undone. '
            'The removal is recorded in the audit log.',
        confirmLabel: 'Remove building',
      );
      if (!confirmed || !mounted) return;
    }

    try {
      await widget.api.delete('/api/buildings/${current.id}', screen: _screen);
    } on ApiException catch (e) {
      if (!mounted || e.code != null) return;
      if (e.statusCode == 409) {
        await showBoxesInTheWayPopup(
          context,
          title: 'Cannot remove building',
          message: e.message,
          boxes: boxesInTheWay(e.details),
        );
      } else {
        // 404 (someone else removed it just now) or another problem: say so, and show the list as it is now
        _say(e.message);
      }
      if (mounted) await _load();
      return;
    }
    if (!mounted) return;
    _say('${current.name} was removed.');
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      session: widget.session,
      active: Section.buildings,
      // Redraws when Master mode is turned on or off
      child: ListenableBuilder(
        listenable: widget.session,
        builder: (context, _) => BuildingsPage(
          buildings: _buildings,
          loading: _loading && !pulling,
          error: _error,
          masterMode: widget.session.masterMode,
          onAdd: _add,
          onRemove: _remove,
          onRetry: _load,
          onRefresh: () => pull(_load),
        ),
      ),
    );
  }
}
