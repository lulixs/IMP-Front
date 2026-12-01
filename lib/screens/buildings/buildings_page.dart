import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/building_list_item.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Building Management (wireframe 11a): the header with the round + button, the note about removing,
/// and one card per building with its box counts and Remove.
///
/// The page only draws. BuildingsScreen loads the list and sends the add and remove requests.
/// While Master mode is off, the list still shows, but + and Remove are hidden and a note says why.
class BuildingsPage extends StatelessWidget {
  /// The latest list from the server, or null before the first one arrives.
  final List<BuildingListItem>? buildings;

  /// True while the list is loading. The old cards stay until the new list arrives.
  final bool loading;

  /// The server's sentence when loading failed, or null.
  final String? error;

  /// Adding and removing need Master mode on this tablet.
  final bool masterMode;

  /// Called by the round + button. BuildingsScreen opens the Add building popup.
  final VoidCallback onAdd;

  /// Called by a card's Remove button.
  final void Function(BuildingListItem building) onRemove;

  /// Called by "Try again" under an error.
  final VoidCallback onRetry;

  const BuildingsPage({
    super.key,
    required this.buildings,
    required this.loading,
    required this.error,
    required this.masterMode,
    required this.onAdd,
    required this.onRemove,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    // No Scaffold of its own: AppShell (sidebar and bottom bar) is the frame, like Boxes
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(),
        // A thin bar while the server answers, without clearing the cards
        SizedBox(height: 3, child: loading ? const LinearProgressIndicator(minHeight: 3) : null),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Building Management', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
                SizedBox(height: 6),
                Text(
                  'Master only. Add or remove storage buildings.',
                  style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: AppColors.ink2),
                ),
              ],
            ),
          ),
          // The round + button, only in Master mode
          if (masterMode)
            IconButton.outlined(
              tooltip: 'Add building',
              iconSize: 30,
              style: IconButton.styleFrom(
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.ink, width: 2),
              ),
              icon: const Icon(Icons.add),
              onPressed: onAdd,
            ),
        ],
      ),
    );
  }

  Widget _body() {
    final list = buildings;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
      children: [
        NoteBox(
          masterMode
              ? 'Removing a building is permanent. A building cannot be removed while any box, '
                  'active or deleted, still uses it.'
              : 'Turn on Master mode to add or remove buildings.',
        ),
        if (error != null) ...[
          ErrorBox(error!),
          Align(
            alignment: Alignment.centerLeft,
            child: SecondaryButton('Try again', expand: false, onPressed: onRetry),
          ),
        ] else if (list == null) ...[
          // Nothing has arrived yet. Only spins while a request is out (after a sign-in problem nothing is coming).
          if (loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        ] else if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('No buildings yet.', style: TextStyle(fontSize: 15, color: AppColors.ink2)),
          )
        else
          for (final building in list)
            _BuildingCard(
              building: building,
              onRemove: masterMode ? () => onRemove(building) : null,
            ),
      ],
    );
  }
}

/// One building: its name, "23 boxes (1 deleted)", and Remove (hidden when [onRemove] is null).
class _BuildingCard extends StatelessWidget {
  final BuildingListItem building;
  final VoidCallback? onRemove;

  const _BuildingCard({required this.building, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(building.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(building.boxCountText, style: const TextStyle(fontSize: 14, color: AppColors.ink2)),
              ],
            ),
          ),
          if (onRemove != null) SecondaryButton('Remove', expand: false, onPressed: onRemove),
        ],
      ),
    );
  }
}

/// The Add building popup (wireframe 11b). [save] sends the name to the server. If it throws an ApiException,
/// the popup stays open and shows the server's sentence (a name that already exists, for example).
/// Returns the added name, or null if the popup was cancelled.
Future<String?> showAddBuildingPopup(BuildContext context, {required Future<void> Function(String name) save}) {
  return showDialog<String>(
    context: context,
    barrierColor: AppColors.overlay,
    builder: (context) => _AddBuildingDialog(save: save),
  );
}

class _AddBuildingDialog extends StatefulWidget {
  final Future<void> Function(String name) save;

  const _AddBuildingDialog({required this.save});

  @override
  State<_AddBuildingDialog> createState() => _AddBuildingDialogState();
}

class _AddBuildingDialogState extends State<_AddBuildingDialog> {
  // The same limit as BUILDING.name and the server (buildings.md)
  static const _maxLength = 100;

  final _name = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    // The same checks and sentences as the server, so a typo is caught without a round trip
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a building name.');
      return;
    }
    if (name.length > _maxLength) {
      setState(() => _error = 'Building names can be at most 100 characters.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.save(name);
    } on ApiException catch (e) {
      if (!mounted) return;
      // A set code means ApiClient already opened another screen (D-168), so the popup just closes
      if (e.code != null) {
        Navigator.of(context).pop();
        return;
      }
      setState(() {
        _saving = false;
        _error = e.message;
      });
      return;
    }
    if (mounted) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.ink, width: 2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 470),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 24, 26, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add building', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              if (_error != null) ErrorBox(_error!),
              const FieldLabel('Name'),
              TextField(
                controller: _name,
                autofocus: true,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _saving ? null : _add(),
                decoration: const InputDecoration(hintText: 'Warehouse 2'),
              ),
              const Hint('A building needs a name'),
              const SizedBox(height: 18),
              // Wrap, like showConfirmPopup, so the buttons never overflow
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 10,
                children: [
                  SecondaryButton(
                    'Cancel',
                    expand: false,
                    onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  ),
                  PrimaryButton('Add building', expand: false, onPressed: _saving ? null : _add),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
