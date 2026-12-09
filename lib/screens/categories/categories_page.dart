import 'package:flutter/material.dart';

import '../../models/category_list_item.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/pull_to_refresh.dart';

/// Categories (wireframes 08a to 08c): one row per category with its emoji, name and active box count, and Edit
/// and Delete buttons.
///
/// It doesn't talk to the server. Connect (CategoriesScreen) loads [categories] and does what the buttons ask.
///
/// Delete can always be tapped, like Remove on Buildings. With Master mode off it shows a lock, and tapping it asks
/// to turn Master mode on first. CategoriesScreen then asks before deleting a category no box uses, and shows the
/// boxes in the way for one that boxes still use.
class CategoriesPage extends StatelessWidget {
  /// The latest list from the server, or null before the first answer.
  final List<CategoryListItem>? categories;

  /// True while a request is out. The old rows stay until the new ones arrive.
  final bool loading;

  /// The server's sentence when loading the list failed, or null.
  final String? error;

  /// The server's sentence when the last Add, Edit or Delete failed, shown above the list, or null.
  final String? actionError;

  /// Whether Master mode is on right now.
  final bool masterMode;

  final VoidCallback onAdd;
  final void Function(CategoryListItem category) onEdit;
  final void Function(CategoryListItem category) onDelete;
  final VoidCallback onRetry;

  /// Called by pull to refresh. The spinner shows until it finishes.
  final Future<void> Function() onRefresh;

  const CategoriesPage({
    super.key,
    required this.categories,
    required this.loading,
    required this.error,
    required this.actionError,
    required this.masterMode,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onRetry,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    // No Scaffold of its own: AppShell (sidebar and bottom bar) is the frame, like the Boxes page
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(),
        SizedBox(height: 3, child: loading ? const LinearProgressIndicator(minHeight: 3) : null),
        Expanded(child: PullToRefresh(onRefresh: onRefresh, child: _body())),
      ],
    );
  }

  Widget _header() {
    final list = categories;
    final subtitle = list == null ? '' : '${list.length} ${list.length == 1 ? 'category' : 'categories'}';
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Categories', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 14, color: AppColors.ink2),
                ),
              ],
            ),
          ),
          // The round + button
          IconButton.filled(
            tooltip: 'New category',
            iconSize: 30,
            style: IconButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: AppColors.onAccent),
            icon: const Icon(Icons.add),
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }

  Widget _body() {
    final list = categories;

    // The first load failed, so there is nothing to show but the problem. A set code means ApiClient already
    // opened another screen and there is no sentence, so the list just stays empty.
    if (list == null) {
      if (loading) return const SizedBox.shrink();
      return PullableCenter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null) ErrorBox(error!),
              SecondaryButton('Try again', expand: false, onPressed: onRetry),
            ],
          ),
        ),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        if (error != null) ...[
          ErrorBox(error!),
          Align(alignment: Alignment.centerLeft, child: SecondaryButton('Try again', expand: false, onPressed: onRetry)),
          const SizedBox(height: 14),
        ],
        if (actionError != null) ErrorBox(actionError!),
        if (list.isEmpty && !loading)
          Padding(
            padding: EdgeInsets.only(top: 24),
            child: Center(
              child: Text('No categories yet. Tap + to add one.', style: TextStyle(fontSize: 14, color: AppColors.ink2)),
            ),
          ),
        for (final c in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _CategoryRow(
              category: c,
              masterMode: masterMode,
              onEdit: () => onEdit(c),
              onDelete: () => onDelete(c),
            ),
          ),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final CategoryListItem category;
  final bool masterMode;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CategoryRow({
    required this.category,
    required this.masterMode,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final c = category;
    final symbol = c.symbol;
    final n = c.activeBoxCount;
    final counts = '$n active ${n == 1 ? 'box' : 'boxes'}';

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (symbol != null) ...[
              Text(symbol, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Text(
                c.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        SizedBox(height: 3),
        Text(counts, style: TextStyle(fontSize: 14, color: AppColors.ink2)),
      ],
    );

    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedButton(
          onPressed: onEdit,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(72, 44),
            foregroundColor: AppColors.ink,
            side: BorderSide(color: AppColors.ink, width: 1.5),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15),
          ),
          child: const Text('Edit'),
        ),
        const SizedBox(width: 12),
        _deleteButton(),
      ],
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      // Buttons beside the text when there is room, under it on a narrow screen
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= 480) {
            return Row(children: [Expanded(child: text), const SizedBox(width: 12), buttons]);
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [text, const SizedBox(height: 12), buttons],
          );
        },
      ),
    );
  }

  // Always tappable, in the danger colors like Delete elsewhere. With Master mode off a lock shows that tapping it
  // asks to turn Master mode on first.
  Widget _deleteButton() {
    return OutlinedButton(
      onPressed: onDelete,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(96, 44),
        backgroundColor: AppColors.panel,
        foregroundColor: AppColors.danger,
        side: BorderSide(color: AppColors.dangerLine, width: 1.5),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w700),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!masterMode) ...[const Icon(Icons.lock_outline, size: 18), const SizedBox(width: 6)],
          const Text('Delete'),
        ],
      ),
    );
  }
}
