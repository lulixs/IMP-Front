import 'package:flutter/material.dart';

import '../theme.dart';

/// The gray explanation box at the top of the Accounts list, with a dashed border like the wireframes. Categories
/// dropped its note in the visual overhaul.
class DashedNote extends StatelessWidget {
  final String text;
  const DashedNote(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CustomPaint(
        foregroundPainter: _DashedBorderPainter(),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: AppColors.note, borderRadius: BorderRadius.circular(14)),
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
      ..color = AppColors.noteBorder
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
