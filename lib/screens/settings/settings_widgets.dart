import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../widgets/common.dart';

/// The pieces the Preferences page and the Store Settings page share.

/// A page's header: its title, with an optional [below] under it (the name pill, or a line of text).
class SettingsHeader extends StatelessWidget {
  final String title;
  final Widget? below;

  const SettingsHeader({super.key, required this.title, this.below});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
          if (below != null) ...[const SizedBox(height: 8), below!],
        ],
      ),
    );
  }
}

/// The scrolling area under the header, at most 720 wide, as on the old Settings page.
class SettingsBody extends StatelessWidget {
  final List<Widget> children;

  /// How it scrolls. Store Settings passes AlwaysScrollableScrollPhysics so a short page can be pulled to refresh.
  final ScrollPhysics? physics;

  const SettingsBody({super.key, required this.children, this.physics});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: physics,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    );
  }
}

/// A white card, with an optional title, like the cards on the Box page.
class SettingsCard extends StatelessWidget {
  final String? title;
  final List<Widget> children;

  const SettingsCard({super.key, this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(title!, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
          ],
          ...children,
        ],
      ),
    );
  }
}

/// A theme picker: Rift, Nord, and Core, each with a small circle in its colors.
class ThemePicker extends StatelessWidget {
  final AppTheme selected;

  /// Null grays the buttons out, while a save is on its way.
  final ValueChanged<AppTheme>? onPicked;

  const ThemePicker({super.key, required this.selected, required this.onPicked});

  @override
  Widget build(BuildContext context) {
    final picked = onPicked;
    return SegmentedButton<AppTheme>(
      showSelectedIcon: false,
      segments: [
        for (final theme in AppTheme.values)
          ButtonSegment(value: theme, label: Text(theme.label), icon: _Swatch(theme.palette)),
      ],
      selected: {selected},
      onSelectionChanged: picked == null ? null : (themes) => picked(themes.first),
    );
  }
}

/// A small circle in a theme's colors, so the theme buttons show what each one looks like: its selected sidebar
/// item's color, ringed with its sidebar.
class _Swatch extends StatelessWidget {
  final AppPalette palette;
  const _Swatch(this.palette);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.navOn,
        border: Border.all(color: palette.sidebar, width: 4),
      ),
    );
  }
}

/// Shown when the store settings can't load: why, and Try again.
class SettingsLoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const SettingsLoadError({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: TextStyle(fontSize: 13.5, color: AppColors.ink2)),
        const SizedBox(height: 12),
        SecondaryButton('Try again', expand: false, onPressed: onRetry),
      ],
    );
  }
}
