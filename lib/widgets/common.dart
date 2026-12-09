import 'package:flutter/material.dart';

import '../theme.dart';
import 'rift_logo.dart';

/// The Rift logo with its name (RIFT over the portal) at the top of the setup and sign-in screens. Those screens
/// use the dark signed-out colors, so the logo's cream letters show where they rise above the portal.
class Logo extends StatelessWidget {
  /// The widest the logo gets, on a screen with room for it.
  final double width;

  /// The most of the screen's height the logo may take. On the tablet turned sideways the screen is short, so the
  /// logo stays at its old size there (220 wide on sign-in, 400 on setup) instead of pushing the form under it (the
  /// PIN keypad, a setup step) further down.
  final double heightShare;

  const Logo({super.key, this.width = 320, this.heightShare = 0.14});

  // The logo is about half as tall as it is wide (the template is 1664 by 843)
  static const _heightPerWidth = 843 / 1664;

  // Never wider than the screen allows, nor taller than its share of the height
  @override
  Widget build(BuildContext context) {
    final byHeight = MediaQuery.sizeOf(context).height * heightShare / _heightPerWidth;
    return LayoutBuilder(
      builder: (context, box) {
        final fits = [width, box.maxWidth, byHeight].reduce((a, b) => a < b ? a : b);
        return RiftLogo(width: fits, withName: true);
      },
    );
  }
}

/// Bold label above a text field.
class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
    );
  }
}

/// Small gray italic note under a text field.
class Hint extends StatelessWidget {
  final String text;
  const Hint(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: AppColors.ink3),
      ),
    );
  }
}

/// Gray box with an explanation at the top of a form.
class NoteBox extends StatelessWidget {
  final String text;
  const NoteBox(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.note,
        border: Border.all(color: AppColors.noteBorder, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: const TextStyle(fontSize: 13, height: 1.45)),
    );
  }
}

/// Bordered box with an error icon and a bold message, shown at the top of a form when
/// something goes wrong, like a wrong password or PIN.
class ErrorBox extends StatelessWidget {
  final String message;
  const ErrorBox(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.ink, width: 2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 20, color: AppColors.ink),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}

/// Filled pill button in the accent color, like "Next" on the setup screens. Full width unless [expand] is false.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool expand;
  const PrimaryButton(this.label, {super.key, this.onPressed, this.expand = true});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: expand ? double.infinity : null,
      height: 46,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: Text(label),
      ),
    );
  }
}

/// Outlined pill button, like "Back" on the setup screens. Full width unless [expand] is false.
class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool expand;
  const SecondaryButton(this.label, {super.key, this.onPressed, this.expand = true});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: expand ? double.infinity : null,
      height: 46,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.card,
          foregroundColor: AppColors.ink,
          side: BorderSide(color: AppColors.ink, width: 1.5),
          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15),
        ),
        child: Text(label),
      ),
    );
  }
}

/// Circle with the first letter of a name, shown next to an employee's name.
class Avatar extends StatelessWidget {
  final String name;
  final double size;
  const Avatar(this.name, {super.key, this.size = 38});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.avatar,
        border: Border.all(color: AppColors.avatarBorder),
      ),
      child: Text(
        name.isEmpty ? '' : name.characters.first.toUpperCase(),
        style: TextStyle(fontSize: size * 0.42, fontWeight: FontWeight.w700, color: AppColors.avatarText),
      ),
    );
  }
}

/// Popup that asks the user to confirm something, with Cancel (or [cancelLabel]) and a filled confirm button.
/// Matches the popups in the wireframes: dark 2px border, rounded corners, dimmed screen behind.
/// Returns true only if the confirm button was tapped. Cancel, tapping outside, and the
/// back button all return false.
Future<bool> showConfirmPopup(
  BuildContext context, {
  required String title,
  // Left out for a plain yes or no question, where the title says it all
  String? message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
}) async {
  final confirmed = await showDialog<bool>(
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
              if (message != null) ...[
                const SizedBox(height: 14),
                Text(message, style: const TextStyle(fontSize: 14, height: 1.5)),
              ],
              const SizedBox(height: 18),
              // Wrap instead of Row: with a long label or large system text, the buttons go onto two lines
              // instead of overflowing the popup.
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 10,
                children: [
                  SecondaryButton(cancelLabel, expand: false, onPressed: () => Navigator.of(context).pop(false)),
                  PrimaryButton(confirmLabel, expand: false, onPressed: () => Navigator.of(context).pop(true)),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return confirmed ?? false;
}
