import 'dart:async';

import 'package:flutter/material.dart';

import '../../appearance.dart';
import '../../models/box.dart';
import '../../models/box_query.dart';
import '../../models/category.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/pull_to_refresh.dart';

/// Boxes list (wireframe 04): search, three filters, and one row per box.
///
/// The page owns what is typed and chosen, and the 300 ms wait after typing. It does not talk to the server:
/// [onQueryChanged] is called with the new [BoxQuery], and Connect (BoxesScreen) sends `GET /api/boxes` and
/// hands back [boxes]. Typing waits 300 ms after the last key. A filter change asks right away.
class BoxesPage extends StatefulWidget {
  /// For the category filter. Empty until they have loaded.
  final List<Category> categories;

  /// True when the Search button opened this page, so the search field is ready to type in.
  final bool focusSearch;

  /// The latest answer from the server, or null before the first one arrives.
  final List<Box>? boxes;

  /// True while a request is out. The old rows stay until the new ones arrive.
  final bool loading;

  /// The server's sentence when the last request failed, or null.
  final String? error;

  /// Called with the search and filters, 300 ms after typing stops and again on each filter change.
  final void Function(BoxQuery query) onQueryChanged;

  /// Called when a row is tapped. Connect calls openBox.
  final void Function(Box box) onOpenBox;

  /// Called when the round + button is tapped. Connect opens New Box.
  final VoidCallback onNewBox;

  /// Called by "Try again" under an error.
  final VoidCallback onRetry;

  /// Called by pull to refresh. The spinner shows until it finishes.
  final Future<void> Function() onRefresh;

  const BoxesPage({
    super.key,
    this.focusSearch = false,
    required this.categories,
    required this.boxes,
    required this.loading,
    required this.error,
    required this.onQueryChanged,
    required this.onOpenBox,
    required this.onNewBox,
    required this.onRetry,
    required this.onRefresh,
  });

  @override
  State<BoxesPage> createState() => _BoxesPageState();
}

class _BoxesPageState extends State<BoxesPage> {
  static const _typingWait = Duration(milliseconds: 300);

  // Dropdown value for "All categories". Real category ids start at 1.
  static const _allCategories = 0;

  final _search = TextEditingController();
  Timer? _timer;

  // What the filters show right now, and the last thing sent to Connect
  BoxQuery _query = const BoxQuery();
  BoxQuery _sent = const BoxQuery();

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  // Each keystroke restarts the wait, so only a pause in typing asks the server
  void _onTyped(String text) {
    _query = _query.copyWith(search: text);
    _timer?.cancel();
    _timer = Timer(_typingWait, _send);
  }

  // A filter was changed: ask now, and drop any wait still running from typing
  void _onFilter(BoxQuery query) {
    setState(() => _query = query);
    _timer?.cancel();
    _send();
  }

  void _send() {
    if (_query == _sent) return;
    _sent = _query;
    widget.onQueryChanged(_query);
  }

  @override
  Widget build(BuildContext context) {
    // No Scaffold of its own: AppShell (sidebar and bottom bar) is the frame, like the dashboard
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(),
        _filters(),
        // A thin bar while the server answers, without clearing the rows
        SizedBox(height: 3, child: widget.loading ? const LinearProgressIndicator(minHeight: 3) : null),
        Expanded(child: PullToRefresh(onRefresh: widget.onRefresh, child: _body())),
      ],
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Boxes', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(_subtitle(), style: TextStyle(fontSize: 14, color: AppColors.ink2)),
              ],
            ),
          ),
          // The round + button
          IconButton.filled(
            tooltip: 'New box',
            iconSize: 30,
            style: IconButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: AppColors.onAccent),
            icon: const Icon(Icons.add),
            onPressed: widget.onNewBox,
          ),
        ],
      ),
    );
  }

  // "Coats: 6 racked, 1 unracked", worked out from the rows on screen. A Racked or Unracked filter shows only its count.
  String _subtitle() {
    final boxes = widget.boxes;
    if (boxes == null) return '';

    final racked = boxes.where((b) => b.isRacked).length;
    final unracked = boxes.length - racked;
    final what = switch (_query.rack) {
      RackFilter.racked => '$racked racked',
      RackFilter.unracked => '$unracked unracked',
      RackFilter.all => '$racked racked, $unracked unracked',
    };

    final id = _query.categoryId;
    final named = widget.categories.where((c) => c.id == id);
    final who = named.isNotEmpty
        ? named.first.name
        : (_query.search.trim().isEmpty ? 'All categories' : 'Matching boxes');
    return '$who: $what';
  }

  // The search box across the whole width, like the box cards under it, and the three filters on a line below.
  // The filters share that line by how much text each needs, and move onto more lines when the screen is too
  // narrow for their words (measured in Inter at 15 point, plus 52 for the padding and the arrow).
  Widget _filters() {
    final category = DropdownButtonFormField<int>(
      isExpanded: true,
      initialValue: _query.categoryId ?? _allCategories,
      decoration: _filterBox,
      items: [
        const DropdownMenuItem(value: _allCategories, child: Text('All categories')),
        for (final c in widget.categories)
          DropdownMenuItem(value: c.id, child: Text(c.symbol == null ? c.name : '${c.symbol} ${c.name}')),
      ],
      onChanged: (id) => _onFilter(
        _query.copyWith(categoryId: (id == null || id == _allCategories ? null : id,)),
      ),
    );
    final rack = DropdownButtonFormField<RackFilter>(
      isExpanded: true,
      initialValue: _query.rack,
      decoration: _filterBox,
      items: const [
        DropdownMenuItem(value: RackFilter.all, child: Text('Racked/Unracked')),
        DropdownMenuItem(value: RackFilter.racked, child: Text('Racked')),
        DropdownMenuItem(value: RackFilter.unracked, child: Text('Unracked')),
      ],
      onChanged: (rack) => _onFilter(_query.copyWith(rack: rack)),
    );
    final sort = DropdownButtonFormField<BoxSort>(
      isExpanded: true,
      initialValue: _query.sort,
      decoration: _filterBox,
      items: const [
        DropdownMenuItem(value: BoxSort.oldest, child: Text('Oldest first')),
        DropdownMenuItem(value: BoxSort.newest, child: Text('Newest first')),
      ],
      onChanged: (sort) => _onFilter(_query.copyWith(sort: sort)),
    );

    const gap = SizedBox(width: 12, height: 12);
    // A larger system text size needs more room for the same words.
    final scale = MediaQuery.textScalerOf(context).scale(15) / 15;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _search,
            autofocus: widget.focusSearch,
            onChanged: _onTyped,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Category name or box ID…',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          gap,
          LayoutBuilder(
            builder: (context, box) {
              // All three on one line, with room for "Racked/Unracked" and "Newest first" (about 530 at 1x)
              if (box.maxWidth >= 530 * scale) {
                return Row(children: [
                  Expanded(flex: 4, child: category),
                  gap,
                  Expanded(flex: 4, child: rack),
                  gap,
                  Expanded(flex: 3, child: sort),
                ]);
              }
              // The category on its own line, rack and sort side by side under it
              if (box.maxWidth >= 380 * scale) {
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  category,
                  gap,
                  Row(children: [Expanded(flex: 4, child: rack), gap, Expanded(flex: 3, child: sort)]),
                ]);
              }
              // One per line
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [category, gap, rack, gap, sort]);
            },
          ),
        ],
      ),
    );
  }

  Widget _body() {
    final boxes = widget.boxes;

    if (widget.error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          ErrorBox(widget.error!),
          Align(
            alignment: Alignment.centerLeft,
            child: SecondaryButton('Try again', expand: false, onPressed: widget.onRetry),
          ),
        ],
      );
    }

    // Nothing has arrived yet. The wheel only spins while a request is out: after a sign-in problem
    // (no sentence to show, since ApiClient opened another screen) nothing is coming, so nothing spins.
    if (boxes == null) {
      return widget.loading ? const Center(child: CircularProgressIndicator()) : const SizedBox.shrink();
    }

    if (boxes.isEmpty) {
      return PullableCenter(
        child: Text('No boxes match.', style: TextStyle(fontSize: 16, color: AppColors.ink2)),
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
      itemCount: boxes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) => BoxRow(box: boxes[i], onTap: () => widget.onOpenBox(boxes[i])),
    );
  }
}

/// The filter dropdowns' padding. The theme's 14 above and below makes a dropdown 52 tall, while a text field
/// is 48, so 12 lines them up with the search box (the Box page's dropdowns do the same).
const _filterBox = InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12));

/// One box in the list: number, category, and the Unracked tag on the left; where it is on the second line;
/// days stored and the fullness pill on the right. The Alerts page uses it too. A box stored too long shows its days
/// in a pill in the alert colors, like the "Stored too long" tags on the dashboard and the Box page, so it stands
/// out in the Boxes list and every row on the Alerts page leads with how long it has been stored.
class BoxRow extends StatelessWidget {
  final Box box;
  final VoidCallback onTap;

  const BoxRow({super.key, required this.box, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final days = box.daysStored;
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Wrap, not Row, so a long category name moves the tag down instead of running off the row
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Box ${boxNumber(box.id)}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                        Text(box.category.name, style: const TextStyle(fontSize: 16)),
                        if (!box.isRacked) const _UnrackedTag(),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${box.building.name} · ${box.shelfLetter}-${box.shelfLevel}',
                      style: TextStyle(fontSize: 14, color: AppColors.ink2),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (box.storedTooLong)
                    _StoredTooLongPill(days)
                  else
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: '$days', style: const TextStyle(fontWeight: FontWeight.w700)),
                          TextSpan(text: days == 1 ? ' day stored' : ' days stored'),
                        ],
                      ),
                      style: const TextStyle(fontSize: 15),
                    ),
                  const SizedBox(height: 8),
                  _FullnessPill(box.fullness),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The days stored of a box stored too long, in the alert colors: "412 days stored".
class _StoredTooLongPill extends StatelessWidget {
  final int days;

  const _StoredTooLongPill(this.days);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: AppColors.alert, borderRadius: BorderRadius.circular(99)),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '$days', style: const TextStyle(fontWeight: FontWeight.w800)),
            TextSpan(text: days == 1 ? ' day stored' : ' days stored'),
          ],
        ),
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.onAlert),
      ),
    );
  }
}

/// The "Unracked" tag: a round pill like the fullness pill, with the Box page's Unracked colors.
class _UnrackedTag extends StatelessWidget {
  const _UnrackedTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.panel,
        border: Border.all(color: AppColors.barBorder),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text('Unracked', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.ink)),
    );
  }
}

/// A round pill with the box's fullness, shaped like the Racked tag on the Box page and filled with the
/// dashboard's color for that fullness. Every pill is as wide as "Empty", the longest word, so they line up.
class _FullnessPill extends StatelessWidget {
  final Fullness fullness;

  const _FullnessPill(this.fullness);

  @override
  Widget build(BuildContext context) {
    final (fill, textColor, label) = switch (fullness) {
      Fullness.empty => (AppColors.barEmpty, AppColors.ink, 'Empty'),
      Fullness.half => (AppColors.half, AppColors.onHalf, 'Half'),
      Fullness.full => (AppColors.full, AppColors.onFull, 'Full'),
    };
    const style = TextStyle(fontSize: 11, fontWeight: FontWeight.w700);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: fill,
        // The outline keeps the Empty pill visible, since its fill is close to the card behind it
        border: Border.all(color: AppColors.barBorder),
        borderRadius: BorderRadius.circular(99),
      ),
      // An invisible "Empty" sets the width, so the pill grows with the system text size but never with its word
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Visibility(visible: false, maintainSize: true, maintainAnimation: true, maintainState: true, child: Text('Empty', style: style)),
          Text(label, style: style.copyWith(color: textColor)),
        ],
      ),
    );
  }
}
