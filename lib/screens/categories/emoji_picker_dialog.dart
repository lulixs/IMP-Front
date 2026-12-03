import 'package:flutter/material.dart';

import '../../theme.dart';

/// Emoji that fit a storeroom of seasonal things, grouped the way an employee would look for them.
/// A short list on purpose: a full emoji picker is a package (emoji_picker_flutter), and swapping it in later
/// only means changing [showEmojiPicker].
const _groups = <(String, List<String>)>[
  ('Clothes', ['🧥', '🧣', '🧤', '🧢', '🎩', '👒', '👕', '👖', '👗', '👘', '🥾', '👟', '👢', '🩴', '🩱', '👙', '🕶️', '🎒']),
  ('Seasons and weather', ['❄️', '⛄', '☃️', '🌷', '🌸', '🌼', '🌻', '🌹', '🍂', '🍁', '🌴', '☀️', '🌈', '☔', '🔥', '🍀']),
  ('Holidays', ['🎄', '🎅', '🎃', '👻', '🦃', '🐰', '🥚', '🐣', '❤️', '🎆', '🎇', '🎁', '🕎', '🪔', '🎉', '🎈']),
  ('Home and fun', ['🛋️', '🛏️', '🪑', '💡', '🕯️', '🖼️', '🧸', '🎲', '⚽', '🏀', '🏖️', '🏊', '🛟', '⛺', '🎣', '🚲']),
  ('Food and other', ['🍎', '🍕', '🍰', '☕', '🍷', '🍴', '📦', '📚', '🧰', '🔧', '🧹', '🪴', '🐶', '🐱', '⭐', '🏷️']),
];

/// Opens the emoji picker. Returns the chosen emoji, or null when it is closed without choosing.
Future<String?> showEmojiPicker(BuildContext context) {
  return showDialog<String>(
    context: context,
    barrierColor: AppColors.overlay,
    builder: (context) => Dialog(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.ink, width: 2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Choose an emoji', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final group in _groups) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 6),
                          child: Text(
                            group.$1,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink2),
                          ),
                        ),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            for (final emoji in group.$2)
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => Navigator.of(context).pop(emoji),
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Center(child: Text(emoji, style: const TextStyle(fontSize: 26))),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
