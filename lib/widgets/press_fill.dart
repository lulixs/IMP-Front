import 'package:flutter/material.dart';

import '../theme.dart';

/// A button that shows it was pressed: a color grows from its center until it covers the whole button, then
/// [onTap] runs, then the color fades. The bottom bar buttons darken, and the sidebar items fill with the
/// selected item's color.
///
/// With a [pressedChild], the button's contents change inside the same circle as it grows, so text can turn to
/// a color that shows on the fill at the same moment the fill reaches it.
///
/// [onTap] waits for the fill to finish, or a new page would cover the animation before anyone saw it.
/// With no [onTap], for something not built yet, it doesn't animate.
class PressFill extends StatefulWidget {
  final VoidCallback? onTap;

  /// The button's corners, so the fill stays inside them.
  final BorderRadius borderRadius;

  /// The fill color. Without one, a see-through black darkens whatever is under the button.
  final Color? color;

  final Widget child;

  /// The button's contents as they look on the fill, such as the same text in a color that shows on it. Without
  /// one, [child] stays as it is and the fill is drawn behind it.
  final Widget? pressedChild;

  const PressFill({
    super.key,
    required this.onTap,
    this.borderRadius = BorderRadius.zero,
    this.color,
    required this.child,
    this.pressedChild,
  });

  @override
  State<PressFill> createState() => _PressFillState();
}

class _PressFillState extends State<PressFill> with TickerProviderStateMixin {
  // 0 is no circle, 1 is a circle that covers the whole button. Short, since the page only opens once it is full.
  // It starts at the touch, so an ordinary tap is usually full by the time the finger lifts.
  late final _fill = AnimationController(vsync: this, duration: const Duration(milliseconds: 60));

  // 1 while pressed, fading to 0 after the button acts
  late final _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1);

  // Set when the touch counted as a tap, so lifting the finger knows not to undo the fill.
  bool _tapped = false;

  @override
  void dispose() {
    _fill.dispose();
    _fade.dispose();
    super.dispose();
  }

  // Starts the fill the moment a finger touches. The tap itself is only recognized a moment later (Flutter waits
  // about 0.1 seconds to rule out a scroll), which would make the fill start late.
  void _down(PointerDownEvent _) {
    _tapped = false;
    _fade.value = 1;
    _fill.forward(from: 0);
  }

  // A touch that didn't count as a tap, like a finger dragged off the button, undoes the fill. The tap, if there
  // was one, is handled during this same event, so by the microtask _tapped is already set.
  void _lift(PointerEvent _) {
    Future.microtask(() {
      if (mounted && !_tapped) _fill.reverse();
    });
  }

  Future<void> _tap() async {
    _tapped = true;
    await _fill.forward(); // finishes the fill if the finger lifted early
    if (!mounted) return;
    widget.onTap!();
    // A page that replaces this one (like Search, or a sidebar item) removes this button. One that opens on top
    // (like Scan) leaves it, so the shade fades for when that page closes.
    if (!mounted) return;
    await _fade.reverse();
    if (mounted) _fill.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      onTap: widget.onTap, // screen readers press it right away, with no animation
      child: Listener(
        onPointerDown: enabled ? _down : null,
        onPointerUp: enabled ? _lift : null,
        onPointerCancel: enabled ? _lift : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? _tap : null,
          child: widget.pressedChild == null ? _paintedBehind() : _drawnOnTop(widget.pressedChild!),
        ),
      ),
    );
  }
}

/// The fill painted behind the contents, for a see-through shade that leaves them showing.
extension on _PressFillState {
  Widget _paintedBehind() {
    return CustomPaint(
      painter: _FillPainter(
        fill: _fill,
        fade: _fade,
        borderRadius: widget.borderRadius,
        color: widget.color ?? AppColors.pressShade,
      ),
      child: widget.child,
    );
  }

  /// The fill and the pressed contents in a circle laid over the button, so both grow together. The pressed
  /// copy only exists while the circle shows, so the button's text is never there twice the rest of the time.
  Widget _drawnOnTop(Widget pressed) {
    return Stack(
      children: [
        widget.child,
        AnimatedBuilder(
          animation: Listenable.merge([_fill, _fade]),
          builder: (context, _) => Positioned.fill(
            child: _fill.value == 0 || _fade.value == 0
                ? const SizedBox.shrink()
                : IgnorePointer(
                    child: ExcludeSemantics(
                      child: FadeTransition(
                        opacity: _fade,
                        child: ClipPath(
                          clipper: _CircleClipper(_fill, widget.borderRadius),
                          child: ColoredBox(color: widget.color ?? AppColors.pressShade, child: pressed),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

/// The growing press circle, inside the button's corners.
class _CircleClipper extends CustomClipper<Path> {
  final Animation<double> fill;
  final BorderRadius borderRadius;

  _CircleClipper(this.fill, this.borderRadius) : super(reclip: fill);

  @override
  Path getClip(Size size) {
    final center = size.center(Offset.zero);
    // Half the diagonal reaches every corner, so at 1 the circle covers the whole button.
    final radius = center.distance * Curves.easeOut.transform(fill.value);
    final circle = Path()..addOval(Rect.fromCircle(center: center, radius: radius));
    final corners = Path()..addRRect(borderRadius.toRRect(Offset.zero & size));
    return Path.combine(PathOperation.intersect, circle, corners);
  }

  @override
  bool shouldReclip(_CircleClipper old) => old.fill != fill || old.borderRadius != borderRadius;
}

/// Paints the press circle behind the button's contents, clipped to its corners.
class _FillPainter extends CustomPainter {
  final Animation<double> fill;
  final Animation<double> fade;
  final BorderRadius borderRadius;
  final Color color;

  _FillPainter({required this.fill, required this.fade, required this.borderRadius, required this.color})
      : super(repaint: Listenable.merge([fill, fade]));

  @override
  void paint(Canvas canvas, Size size) {
    if (fill.value == 0 || fade.value == 0) return;
    final center = size.center(Offset.zero);
    // Half the diagonal reaches every corner, so at 1 the circle covers the whole button.
    final radius = center.distance * Curves.easeOut.transform(fill.value);
    final faded = color.withValues(alpha: color.a * fade.value);
    canvas.save();
    canvas.clipRRect(borderRadius.toRRect(Offset.zero & size));
    canvas.drawCircle(center, radius, Paint()..color = faded);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FillPainter old) =>
      old.fill != fill || old.fade != fade || old.borderRadius != borderRadius || old.color != color;
}
