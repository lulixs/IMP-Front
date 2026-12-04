import 'package:flutter/material.dart';

import '../../models/dashboard.dart';
import '../../theme.dart';
import 'category_card.dart';

/// The dashboard's content (wireframe 03a): title, headline, the fullness key, and
/// one card per category. It only draws the [DashboardData] it is given and never
/// loads data itself, so DashboardPage gives it the API's data and tests can give it their own.
class DashboardView extends StatelessWidget {
  final DashboardData data;

  const DashboardView({super.key, required this.data});

  /// One CategoryCard per category in [data], in the order given.
  List<Widget> _cards() {
    final cards = <Widget>[];

    for (final cat in data.categories) {
      cards.add(CategoryCard(category: cat));
    }

    return cards;
  }

  String _headline() {
    var boxes = 0;
    for (final category in data.categories) {
      boxes += category.total;
    }
    final categories = data.categories.length;
    return '$boxes racked ${boxes == 1 ? 'box' : 'boxes'} in '
        '$categories ${categories == 1 ? 'category' : 'categories'}.';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 16),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Dashboard', style: TextStyle(fontSize: 30, height: 1.1, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
              const SizedBox(height: 6),
              Text(_headline(), style: TextStyle(fontSize: 13, color: AppColors.ink2)),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            // Always scrollable, so pull to refresh works even when the cards fit on the screen
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The key on the left, and the note pushed to the right edge
                Row(
                  children: [
                    _KeyItem(AppColors.full, 'Full'),
                    const SizedBox(width: 14),
                    _KeyItem(AppColors.half, 'Half'),
                    const SizedBox(width: 14),
                    _KeyItem(AppColors.barEmpty, 'Empty'),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Unracked and deleted boxes are not counted',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 11, color: AppColors.ink2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (data.categories.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Text('No categories yet.', style: TextStyle(fontSize: 14, color: AppColors.ink3)),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      // 3 cards per row on a tablet, fewer on narrower screens.
                      const gap = 12.0;
                      final columns = constraints.maxWidth >= 480 ? 3 : (constraints.maxWidth >= 300 ? 2 : 1);
                      // A hair under the exact share, so rounding can't push the last card onto the next row.
                      // Not rounded to a whole number: the style page's cards are 152.7 wide, and rounding
                      // down to 152 is enough to wrap a name like "Easter Baskets" onto a second line.
                      final cardWidth = (constraints.maxWidth - gap * (columns - 1)) / columns - 0.01;
                      // Cards are as tall as their text, so a long line or a larger system
                      // text size makes the card taller instead of cutting it off.
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [for (final card in _cards()) SizedBox(width: cardWidth, child: card)],
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One entry in the Full / Half / Empty key.
class _KeyItem extends StatelessWidget {
  final Color color;
  final String label;

  const _KeyItem(this.color, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.line),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 13)),
      ],
    );
  }
}
