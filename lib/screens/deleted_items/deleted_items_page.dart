import 'package:flutter/material.dart';

import '../../appearance.dart';
import '../../models/box.dart';
import '../../theme.dart';
import '../../widgets/box_helpers.dart';
import '../../widgets/common.dart';

/// Deleted Items (wireframe 13a): the header, a note about what shows here, and one card per soft-deleted box
/// with where it was, who deleted it and when, and Restore.
///
/// The page only draws. DeletedItemsScreen loads the list and sends the restores.
/// While Master mode is off, no list shows, only a note saying to turn it on.
class DeletedItemsPage extends StatelessWidget {
  /// The latest list from the server, most recently deleted first, or null before the first one arrives.
  final List<Box>? boxes;

  /// True while the list is loading. The old cards stay until the new list arrives.
  final bool loading;

  /// The server's sentence when loading failed, or null.
  final String? error;

  /// Every call on this page needs Master mode on this tablet.
  final bool masterMode;

  /// The box whose restore is waiting on the server. Its Restore button is greyed out meanwhile.
  final int? restoring;

  /// Called by a card's Restore button.
  final void Function(Box box) onRestore;

  /// Called by "Try again" under an error.
  final VoidCallback onRetry;

  const DeletedItemsPage({
    super.key,
    required this.boxes,
    required this.loading,
    required this.error,
    required this.masterMode,
    required this.restoring,
    required this.onRestore,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    // No Scaffold of its own: AppShell (sidebar and bottom bar) is the frame, like Buildings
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
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Deleted Items', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            'Master only. Restore deleted boxes.',
            style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: AppColors.ink2),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    final list = boxes;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
      children: [
        NoteBox(
          masterMode
              ? 'Only deleted boxes appear here. Restoring a box puts it back in search, the dashboard, and alerts, '
                  'racked or unracked as it was. Categories and buildings are deleted permanently from their own pages.'
              : 'Turn on Master mode to see and restore deleted boxes.',
        ),
        if (!masterMode)
          const SizedBox.shrink()
        else if (error != null) ...[
          ErrorBox(error!),
          Align(
            alignment: Alignment.centerLeft,
            child: SecondaryButton('Try again', expand: false, onPressed: onRetry),
          ),
        ] else if (list == null) ...[
          // Nothing has arrived yet. Only spins while a request is out (after a sign-in problem nothing is coming).
          if (loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        ] else if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text('No deleted boxes.', style: TextStyle(fontSize: 15, color: AppColors.ink2)),
          )
        else
          for (final box in list)
            _DeletedBoxCard(
              box: box,
              onRestore: restoring == null ? () => onRestore(box) : null,
            ),
      ],
    );
  }
}

/// One deleted box: "Box #19  Summer", where it was, "Deleted 11/29/26 by Thomas Anos", and Restore
/// (greyed out when [onRestore] is null, while any restore is waiting on the server).
class _DeletedBoxCard extends StatelessWidget {
  final Box box;
  final VoidCallback? onRestore;

  const _DeletedBoxCard({required this.box, required this.onRestore});

  @override
  Widget build(BuildContext context) {
    final deletedAt = box.deletedAt;
    final deletedBy = box.deletedBy;
    final symbol = box.category.symbol;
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
                // Wrap, not Row, so a long category name moves down instead of running off the card
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Box ${boxNumber(box.id)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                    Text(symbol == null ? box.category.name : '$symbol ${box.category.name}',
                        style: const TextStyle(fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${box.building.name} · Shelf ${box.shelfLetter}, Level ${box.shelfLevel}',
                  style: TextStyle(fontSize: 14, color: AppColors.ink2),
                ),
                if (deletedAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    deletedBy == null
                        ? 'Deleted ${formatDate(deletedAt)}'
                        : 'Deleted ${formatDate(deletedAt)} by ${deletedBy.name}',
                    style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: AppColors.ink2),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 16),
          SecondaryButton('Restore', expand: false, onPressed: onRestore),
        ],
      ),
    );
  }
}
