import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Pull down to load the page again, the same on every page that has it. Mouse and trackpad drags count too, so it
/// also works in Chrome.
///
/// The scroll view inside needs `physics: const AlwaysScrollableScrollPhysics()`, or a list shorter than the screen
/// can't be pulled. For a message that sits in the middle of the page, use [PullableCenter].
class PullToRefresh extends StatelessWidget {
  /// Loads the page again. The spinner shows until it finishes.
  final Future<void> Function() onRefresh;
  final Widget child;

  const PullToRefresh({super.key, required this.onRefresh, required this.child});

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.trackpad},
      ),
      child: RefreshIndicator(onRefresh: onRefresh, child: child),
    );
  }
}

/// [child] in the middle of the space, inside a scroll view that can always be pulled, so a page showing only a
/// message ("No boxes match.") can still be pulled to refresh.
class PullableCenter extends StatelessWidget {
  final Widget child;

  const PullableCenter({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight, minWidth: constraints.maxWidth),
          child: Center(child: child),
        ),
      ),
    );
  }
}

/// For a screen whose pull to refresh runs its normal load. [pulling] is true while the pull's spinner shows, so the
/// screen can hide its thin loading bar instead of showing two at once:
///
/// ```dart
/// onRefresh: () => pull(_load),
/// loading: _loading && !pulling,
/// ```
mixin PullToRefreshState<T extends StatefulWidget> on State<T> {
  bool pulling = false;

  Future<void> pull(Future<void> Function() load) async {
    setState(() => pulling = true);
    try {
      await load();
    } finally {
      if (mounted) setState(() => pulling = false);
    }
  }
}
