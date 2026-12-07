import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// The Rift logo (the R over the portal), drawn from the black and white template, logo_r_bw.svg in the team's
/// logo folder (IMP/3_Design/logo). The template's seven shapes are filled with the theme's [LogoColors] as the
/// app runs, so the logo changes with the theme and needs no image files.
class RiftLogo extends StatelessWidget {
  final double width;

  const RiftLogo({super.key, this.width = 140});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Rift logo',
      image: true,
      child: CustomPaint(
        size: Size(width, width * _viewHeight / _viewWidth),
        painter: _RiftLogoPainter(AppColors.logo),
      ),
    );
  }
}

// The template's viewBox: -8 -514 1904 1344.
const double _viewLeft = -8, _viewTop = -514, _viewWidth = 1904, _viewHeight = 1344;

// The path data from logo_r_bw.svg, unchanged. The portal's bands go from the rim (band 1) to the center (core).
const _band1 = 'M71.37,640.4L0.52,247.11L492.83,32.5L1101.22,0.29'
    'L1663.16,139.14L1887.66,477.19L1151.87,821.17L71.37,640.4Z';
const _band2 = 'M199.19,569.44L207.84,271.36L626.03,114.72L1129.87,104.85'
    'L1568.74,240.46L1654.81,525.85L970.28,750.98L199.19,569.44Z';
const _band3 = 'M1487.61,559.19L892.75,714.27L316.69,551.04L356.1,317.06'
    'L706.98,198.71L1125.19,198.71L1472.26,322.7L1487.61,559.19Z';
const _band4 = 'M1357.46,593.16L892.15,714.4L410.29,576.89L474.89,388.81'
    'L776.54,299.41L1123.05,310.01L1391.15,422.97L1357.46,593.16Z';
const _band5 = 'M1326.78,524.15L1283.57,612.5L892.65,714.22L491.32,600.57'
    'L568.09,466.91L831.06,401.18L1120.56,419.58L1326.78,524.15Z';
const _core = 'M1210.14,631.67L892.51,714.22L619.27,636.75L666.02,582.75'
    'L881.88,539.95L1107.41,564.24L1210.14,631.67Z';
const _letters = 'M950.1,669L677.01,669L508.97,491L248,491L248,669L42,669L42,237L248,237L248,324L610.2,324'
    'C664.49,324 707.46,300.4 701.1,240.4C696.1,193.23 652.43,174 609.2,174L-0.01,174L137.98,0L597.2,0'
    'C627.01,0 658.25,5.03 687.6,10.9C804.63,34.31 897.13,99.06 908,225.5C915.34,310.93 875.61,390.88 802.7,436.2'
    'C787.04,445.93 770.1,452.03 754,460.5C752.56,461.26 749.98,463.98 749.2,464.3L950.1,669Z';

class _RiftLogoPainter extends CustomPainter {
  final LogoColors colors;

  _RiftLogoPainter(this.colors);

  // Built once: the shapes never change, only their colors.
  static final _paths = [for (final d in [_band1, _band2, _band3, _band4, _band5, _core, _letters]) _parse(d)];

  @override
  void paint(Canvas canvas, Size size) {
    final fills = [colors.band1, colors.band2, colors.band3, colors.band4, colors.band5, colors.core, colors.letters];
    canvas.save();
    // From the template's coordinates to the widget's
    canvas.scale(size.width / _viewWidth);
    canvas.translate(-_viewLeft, -_viewTop);
    for (var i = 0; i < 6; i++) {
      canvas.drawPath(_paths[i], Paint()..color = fills[i]);
    }
    // The R has its own transform in the template: translate(319.30 -410.85) rotate(-8) scale(1.1016)
    canvas.translate(319.30, -410.85);
    canvas.rotate(-8 * math.pi / 180);
    canvas.scale(1.1016);
    canvas.drawPath(_paths[6], Paint()..color = fills[6]);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RiftLogoPainter old) => old.colors != colors;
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
