import 'package:flutter/material.dart';

import '../../models/dashboard.dart';
import '../../theme.dart';

/// One category on the dashboard (wireframe 03a): name, racked box count, the
/// fullness bar and counts, and how many boxes are stored too long.
class CategoryCard extends StatelessWidget {
  final DashboardCategory category;

  const CategoryCard({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final c = category;
    final symbol = c.symbol;

    // At least 202 tall, with the alert line at the bottom, like the style page. IntrinsicHeight lets the Spacer
    // push it down without a fixed height, so a larger system text size still makes the card taller.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 202),
      child: IntrinsicHeight(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 42,
                child: Text(
                  symbol == null ? c.name : '$symbol ${c.name}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.2),
                ),
              ),
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${c.total}',
                      style: TextStyle(fontSize: 18, height: 1, fontWeight: FontWeight.w700, color: AppColors.ink),
                    ),
                    TextSpan(text: c.total == 1 ? ' racked box' : ' racked boxes'),
                  ],
                ),
                style: TextStyle(fontSize: 13.5, color: AppColors.ink2),
              ),
              const SizedBox(height: 9),
              _FullnessBar(full: c.fullCount, half: c.halfCount, empty: c.emptyCount),
              const SizedBox(height: 7),
              // The three counts on one line with 8 between them, like the style page. A line too long for the
              // card (big numbers, or a large system text size) shrinks to fit instead of wrapping.
              DefaultTextStyle.merge(
                style: TextStyle(fontSize: 12, color: AppColors.ink2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [Text('${c.fullCount} full'), Text('${c.halfCount} half'), Text('${c.emptyCount} empty')],
                  ),
                ),
              ),
              const Spacer(),
              const SizedBox(height: 12),
              if (c.storedTooLongCount > 0)
                _Tag('${c.storedTooLongCount} stored too long')
              else
                Text('No alerts', style: TextStyle(fontSize: 12, color: AppColors.ink2)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bar split into full, half, and empty parts, each as wide as its share of the boxes.
class _FullnessBar extends StatelessWidget {
  final int full;
  final int half;
  final int empty;

  const _FullnessBar({required this.full, required this.half, required this.empty});

  @override
  Widget build(BuildContext context) {
    // With no boxes the bar stays empty. Expanded needs a flex above 0, so parts
    // with no boxes are left out rather than given a width of 0.
    final parts = [
      if (full > 0) Expanded(flex: full, child: Container(color: AppColors.full)),
      if (half > 0) Expanded(flex: half, child: Container(color: AppColors.half)),
      if (empty > 0) Expanded(flex: empty, child: Container(color: AppColors.barEmpty)),
    ];
    return Container(
      height: 12,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: AppColors.barEmpty, borderRadius: BorderRadius.circular(6)),
      // A 2 point gap in the card's color between the parts, like the style page
      child: Row(
        children: [
          for (var i = 0; i < parts.length; i++) ...[
            if (i > 0) Container(width: 2, color: AppColors.card),
            parts[i],
          ],
        ],
      ),
    );
  }
}

/// Small rounded label in the alert color, used for the stored too long alert.
class _Tag extends StatelessWidget {
  final String text;

  const _Tag(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: AppColors.alert, borderRadius: BorderRadius.circular(99)),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.onAlert),
      ),
    );
  }
}
