import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// The Rift logo, drawn from the black and white templates in the team's logo folder (IMP/3_Design/logo): the R
/// over the portal (R_logo.svg, in the sidebar), or with [withName] the word RIFT over the portal (TEXT_logo.svg, on
/// the setup and sign-in screens). Each template has five layers, filled with the theme's [LogoColors] as the app
/// runs, so the logo changes with the theme and needs no image files: the outline, the portal's three bands, and
/// the core (the portal's center and the letters).
class RiftLogo extends StatelessWidget {
  final double width;

  /// The word RIFT over the portal, instead of the R.
  final bool withName;

  const RiftLogo({super.key, this.width = 140, this.withName = false});

  @override
  Widget build(BuildContext context) {
    final view = withName ? _nameView : _rView;
    return Semantics(
      label: 'Rift logo',
      image: true,
      child: CustomPaint(
        size: Size(width, width * view.height / view.width),
        painter: _RiftLogoPainter(AppColors.logo, withName: withName),
      ),
    );
  }
}

/// A template's viewBox, its letters' transform (translate, then rotate, then scale), and the width of the stroke
/// that draws the outline around the letters, in the letters' own units.
typedef _Template = ({
  double left,
  double top,
  double width,
  double height,
  double dx,
  double dy,
  double angle,
  double scale,
  double letterStroke,
});

// R_logo.svg: viewBox -34 -453 1664 1085, the R at translate(295.05 -341.99) rotate(-8) scale(0.9305)
const _Template _rView = (
  left: -34, top: -453, width: 1664, height: 1085,
  dx: 295.05, dy: -341.99, angle: -8, scale: 0.9305, letterStroke: 47.29,
);

// TEXT_logo.svg: viewBox -34 -211 1664 843, the word at translate(102.22 -57.30) rotate(-5) scale(0.5077)
const _Template _nameView = (
  left: -34, top: -211, width: 1664, height: 843,
  dx: 102.22, dy: -57.30, angle: -5, scale: 0.5077, letterStroke: 86.67,
);

// The stroke drawn around the portal's outer band for its outline (22 outside the shape, so 44 wide)
const double _portalStroke = 44;

// The path data from the templates, unchanged. The portal's bands go from the rim (band 1) to the center (core).
const _band1 = 'M56.48,456.45L0.25,177.64L445.77,14.9L1020.18,-0.25L1511.28,131.17L1594.26,396.94L889.24,600.94L56.48,456.45Z';
const _band2 = 'M1352.94,419.08L785.78,538.42L221.8,418.75L247.14,238.73L588.38,144.64L997.64,144.64L1334.53,238.69'
    'L1352.94,419.08Z';
const _band3 = 'M1180.72,455.18L785.87,538.49L363.72,448.77L410.28,322.16L671.68,259.28L974.89,265.84L1209.28,343.51'
    'L1180.72,455.18Z';
const _core = 'M1137.03,464.38L786,538.48L476.67,472.83L525.76,412.91L743.71,373.27L980.04,389.71L1137.03,464.38Z';
// The R, in R.svg and R_logo.svg
const _r = 'M950.1,669L677.01,669L508.97,491L248,491L248,669L42,669L42,237L248,237L248,324L610.2,324'
    'C664.49,324 707.46,300.4 701.1,240.4C696.1,193.23 652.43,174 609.2,174L-0.01,174L137.98,0L597.2,0'
    'C627.01,0 658.25,5.03 687.6,10.9C804.63,34.31 897.13,99.06 908,225.5C915.34,310.93 875.61,390.88 802.7,436.2'
    'C787.04,445.93 770.1,452.03 754,460.5C752.56,461.26 749.98,463.98 749.2,464.3L950.1,669Z';
// The word RIFT in TEXT.svg and TEXT_logo.svg: the same R, then I, F, and T.
const _word = 'M950.1,669L677.01,669L508.97,491L248,491L248,669L42,669L42,237L248,237L248,324L610.2,324'
    'C664.49,324 707.46,300.4 701.1,240.4C696.1,193.23 652.43,174 609.2,174L-0.01,174L137.98,0L597.2,0'
    'C627.01,0 658.25,5.03 687.6,10.9C804.63,34.31 897.13,99.06 908,225.5C915.34,310.93 875.61,390.88 802.7,436.2'
    'C787.04,445.93 770.1,452.03 754,460.5C752.56,461.26 749.98,463.98 749.2,464.3L950.1,669Z'
    'M1213,669L1006,669L1006,0L1213,0L1213,669Z'
    'M2694,0L2558.03,174L2347,174L2347,669L2141,669L2141,174L1510,174L1510,323L2015,323L1884.46,490L1510,490'
    'L1510,669L1303,669L1303,0L2694,0Z';

class _RiftLogoPainter extends CustomPainter {
  final LogoColors colors;
  final bool withName;

  _RiftLogoPainter(this.colors, {this.withName = false});

  // Built once: the shapes never change, only their colors.
  static final _portal = [for (final d in [_band1, _band2, _band3, _core]) _parse(d)];
  static final _rPath = _parse(_r);
  static final _wordPath = _parse(_word);

  // A sharp-cornered stroke in the outline color, drawn under a shape so only its outer half shows
  Paint _outline(double width) => Paint()
    ..color = colors.outline
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.miter
    ..strokeMiterLimit = 20;

  @override
  void paint(Canvas canvas, Size size) {
    final view = withName ? _nameView : _rView;
    final fills = [colors.band1, colors.band2, colors.band3, colors.core];
    canvas.save();
    // From the template's coordinates to the widget's
    canvas.scale(size.width / view.width);
    canvas.translate(-view.left, -view.top);
    canvas.drawPath(_portal[0], _outline(_portalStroke));
    for (var i = 0; i < 4; i++) {
      canvas.drawPath(_portal[i], Paint()..color = fills[i]);
    }
    // The letters have their own transform in the template
    canvas.translate(view.dx, view.dy);
    canvas.rotate(view.angle * math.pi / 180);
    canvas.scale(view.scale);
    final letters = withName ? _wordPath : _rPath;
    canvas.drawPath(letters, _outline(view.letterStroke));
    canvas.drawPath(letters, Paint()..color = colors.core);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RiftLogoPainter old) => old.colors != colors || old.withName != withName;
}

/// Reads SVG path data with the commands the template uses: M, L, C, and Z, all with absolute coordinates.
Path _parse(String d) {
  final path = Path()..fillType = PathFillType.evenOdd;
  final tokens = RegExp(r'[MLCZ]|-?[\d.]+').allMatches(d).map((m) => m[0]!).toList();
  var i = 0;
  double next() => double.parse(tokens[i++]);
  var command = '';
  while (i < tokens.length) {
    if (RegExp('[MLCZ]').hasMatch(tokens[i])) command = tokens[i++];
    switch (command) {
      case 'M':
        path.moveTo(next(), next());
        command = 'L'; // more points after M are lines
      case 'L':
        path.lineTo(next(), next());
      case 'C':
        path.cubicTo(next(), next(), next(), next(), next(), next());
      case 'Z':
        path.close();
    }
  }
  return path;
}
