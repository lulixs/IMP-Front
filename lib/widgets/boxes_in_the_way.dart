import 'package:flutter/material.dart';

import '../appearance.dart';
import '../theme.dart';
import 'common.dart';

/// One box that blocks a delete, from a 409's `details` (D-204). Building and category deletes both send these.
class BoxInTheWay {
  final int id;
  final bool isDeleted;

  const BoxInTheWay({required this.id, required this.isDeleted});

  factory BoxInTheWay.fromJson(Map<String, dynamic> json) {
    return BoxInTheWay(
      id: json['id'] as int,
      isDeleted: json['isDeleted'] as bool,
    );
  }
}

/// The boxes in an error's details, or an empty list if it has none.
List<BoxInTheWay> boxesInTheWay(Map<String, dynamic>? details) {
  final boxes = details?['boxes'];
  if (boxes is! List) return const [];
  return [for (final box in boxes) BoxInTheWay.fromJson(box as Map<String, dynamic>)];
}

/// The boxes under a "cannot be removed" message, one row each, every other row shaded (wireframe 11a).
/// A long list scrolls inside its own space, so the popup's OK button stays on screen.
class BoxesInTheWayList extends StatelessWidget {
  final List<BoxInTheWay> boxes;

  const BoxesInTheWayList({super.key, required this.boxes});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 260),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < boxes.length; i++)
                Container(
                  color: i.isEven ? AppColors.panel : null,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      SizedBox(width: 130, child: Text('Box ${boxNumber(boxes[i].id)}', style: _mono)),
                      Text(boxes[i].isDeleted ? 'soft-deleted' : 'active', style: _mono),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// A getter, not a constant, so it follows the theme in use.
TextStyle get _mono => TextStyle(fontFamily: 'monospace', fontSize: 14, color: AppColors.ink);

/// The popup for a delete the server refused because boxes still use the thing (wireframe 11a):
/// [title], the server's sentence, the boxes, and OK.
Future<void> showBoxesInTheWayPopup(
  BuildContext context, {
  required String title,
  required String message,
  required List<BoxInTheWay> boxes,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: AppColors.overlay,
    builder: (context) => Dialog(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.ink, width: 2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 470),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 24, 26, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              Text(message, style: const TextStyle(fontSize: 14, height: 1.5)),
              if (boxes.isNotEmpty) ...[
                const SizedBox(height: 16),
                BoxesInTheWayList(boxes: boxes),
              ],
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerRight,
                child: PrimaryButton('OK', expand: false, onPressed: () => Navigator.of(context).pop()),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
