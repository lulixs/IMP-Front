import 'package:flutter/material.dart';

import '../../models/category_list_item.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Categories (wireframes 08a to 08c): one row per category with its emoji, name and active box count, and Edit
/// and Delete buttons.
///
/// It doesn't talk to the server. Connect (CategoriesScreen) loads [categories] and does what the buttons ask.
///
/// Delete has three looks, all from the wireframes:
/// - Master mode off: grayed out with a lock (08a), for every row.
/// - Master mode on and the category is in use: grayed out, and the row says "in use, cannot be deleted" (08b).
/// - Master mode on and no box uses it: ready to tap, and it asks first.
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
  });

  @override
  Widget build(BuildContext context) {
    // No Scaffold of its own: AppShell (sidebar and bottom bar) is the frame, like the Boxes page
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(),
        SizedBox(height: 3, child: loading ? const LinearProgressIndicator(minHeight: 3) : null),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _header() {
    final list = categories;
    final subtitle = list == null ? '' : '${list.length} ${list.length == 1 ? 'category' : 'categories'}';
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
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
                  style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: AppColors.ink2),
                ),
              ],
            ),
          ),
          // The round + button
          IconButton.filled(
            tooltip: 'New category',
            iconSize: 30,
            style: IconButton.styleFrom(backgroundColor: AppColors.ink, foregroundColor: Colors.white),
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
      return Center(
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
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        if (error != null) ...[
          ErrorBox(error!),
          Align(alignment: Alignment.centerLeft, child: SecondaryButton('Try again', expand: false, onPressed: onRetry)),
          const SizedBox(height: 14),
        ],
        if (actionError != null) ErrorBox(actionError!),
        const _InfoNote(
          'Any employee can add a category or edit its name and symbol. Only the Master account can delete a '
          'category, with Master mode on. Deleting is permanent and is blocked while any box, active or deleted, '
          'uses the category.',
        ),
        if (list.isEmpty && !loading)
          const Padding(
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
    // 08b: the "in use" words only show with Master mode on, since that is when Delete could have been used
    final counts = '$n active ${n == 1 ? 'box' : 'boxes'}${masterMode && c.inUse ? ' · in use, cannot be deleted' : ''}';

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
        const SizedBox(height: 3),
        Text(counts, style: const TextStyle(fontSize: 14, color: AppColors.ink2)),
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
            side: const BorderSide(color: AppColors.ink, width: 1.5),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontSize: 15),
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

  Widget _deleteButton() {
    final canDelete = masterMode && !category.inUse;

    if (canDelete) {
      return OutlinedButton(
        onPressed: onDelete,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(96, 44),
          backgroundColor: const Color(0xFFE2E2E2),
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.ink, width: 1.5),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: const Text('Delete'),
      );
    }

    // Grayed out: locked while Master mode is off (08a), or in use (08b). The tooltip says which.
    return Tooltip(
      message: masterMode ? 'In use, cannot be deleted' : 'Turn on Master mode to delete a category',
      child: OutlinedButton(
        onPressed: null,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(96, 44),
          disabledBackgroundColor: const Color(0xFFEDEDED),
          disabledForegroundColor: AppColors.ink4,
          side: const BorderSide(color: AppColors.line, width: 1.5),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!masterMode) ...[const Icon(Icons.lock_outline, size: 18), const SizedBox(width: 6)],
            const Text('Delete'),
          ],
        ),
      ),
    );
  }
}

/// The gray note at the top of the list, with a dashed border like the wireframe.
class _InfoNote extends StatelessWidget {
  final String text;
  const _InfoNote(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CustomPaint(
        foregroundPainter: _DashedBorderPainter(),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: const Color(0xFFEFEFEF), borderRadius: BorderRadius.circular(14)),
          child: Text(text, style: const TextStyle(fontSize: 14, height: 1.45)),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.ink3
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final outline = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)));
    for (final metric in outline.computeMetrics()) {
      double at = 0;
      while (at < metric.length) {
        canvas.drawPath(metric.extractPath(at, at + 5), paint);
        at += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
