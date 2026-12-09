import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../appearance.dart';
import '../../models/box.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../boxes/open_box.dart';

/// The box number in a box label's QR code, or null if the code isn't an IMP label.
/// A label holds `IMP-` and the box number, like `IMP-6789` (D-107).
int? boxIdFromCode(String code) {
  final match = RegExp(r'^IMP-(\d{1,9})$').firstMatch(code.trim());
  return match == null ? null : int.parse(match.group(1)!);
}

/// Builds the camera view. It calls onCode with the text of each QR code it reads inside the crosshair, again and
/// again while the code stays there. Tests pass a fake camera.
typedef CameraBuilder = Widget Function(BuildContext context, void Function(String code) onCode);

/// The side of the square crosshair in the middle of the screen. Only a code inside it is read.
const viewfinderSize = 300.0;

/// The crosshair's square in a camera view of [size]: centered, [viewfinderSize] on each side.
Rect viewfinderRect(Size size) =>
    Rect.fromCenter(center: size.center(Offset.zero), width: viewfinderSize, height: viewfinderSize);

/// QR scanner (US-10, wireframes 05a to 05c). It reads a box label and opens the box with openBox, which swaps
/// this screen for the Box page, so Back from the Box page returns to where Scan was tapped.
///
/// Only a code inside the crosshair is read, and it has to stay there for [holdTime] before anything happens, so a
/// label next to the one wanted isn't opened by mistake. The crosshair turns the theme's bright color as soon as it
/// reads a box label, and a bar fills while it is held. Pulling the camera away before then turns it back.
///
/// - A code that isn't `IMP-` and a number, or a box the server doesn't have, shows "No box matches this code" (05b).
///   A code that isn't a label never reaches the server.
/// - A soft-deleted box shows when it was deleted (05c), by "an employee" without a name.
/// - A failed load (no connection, for example) shows the server's sentence.
///
/// Every sheet has Back and Scan again.
class ScannerPage extends StatefulWidget {
  /// Null uses the tablet's camera. Tests give a fake one.
  final CameraBuilder? camera;

  const ScannerPage({super.key, this.camera});

  /// How long a code has to stay in the crosshair before it is looked up.
  static const holdTime = Duration(milliseconds: 1500);

  /// A code not read again for this long has left the crosshair, and the hold starts over. The camera reads a code
  /// in view about every 0.25 seconds, so this allows a couple of missed reads.
  static const lostAfter = Duration(milliseconds: 600);

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

/// What the bottom of the screen shows: the instructions while scanning, or a sheet after a scan that didn't open.
sealed class _Sheet {
  const _Sheet();
}

class _NoMatch extends _Sheet {
  const _NoMatch();
}

class _Deleted extends _Sheet {
  final Box box;
  const _Deleted(this.box);
}

class _Failed extends _Sheet {
  final String message;
  const _Failed(this.message);
}

class _ScannerPageState extends State<ScannerPage> with SingleTickerProviderStateMixin {
  // The sheet on show, or null while scanning
  _Sheet? _sheet;

  // True from a good scan until openBox answers. The camera keeps reading the same label many times a
  // second, so every read in between is ignored.
  bool _opening = false;

  // The code being held in the crosshair, or null when there is none
  String? _holding;

  // Runs from 0 to 1 over holdTime while a code is held, and looks it up when it reaches 1. The bar shows it.
  late final _hold = AnimationController(vsync: this, duration: ScannerPage.holdTime)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _holdDone();
    });

  // Ends the hold when the code stops being read
  Timer? _lost;

  @override
  void dispose() {
    _lost?.cancel();
    _hold.dispose();
    super.dispose();
  }

  /// Each read from the camera. A new code starts the hold, and the same code again keeps it going.
  void _onRead(String code) {
    if (_opening || _sheet != null) return;
    if (code != _holding) {
      setState(() => _holding = code);
      _hold.forward(from: 0);
    }
    _lost?.cancel();
    _lost = Timer(ScannerPage.lostAfter, _stopHolding);
  }

  void _stopHolding() {
    _lost?.cancel();
    _hold.reset();
    if (mounted && _holding != null) setState(() => _holding = null);
  }

  void _holdDone() {
    final code = _holding;
    _stopHolding();
    if (code != null) _onCode(code);
  }

  Future<void> _onCode(String code) async {
    if (_opening || _sheet != null) return;
    final id = boxIdFromCode(code);
    if (id == null) {
      setState(() => _sheet = const _NoMatch());
      return;
    }

    _opening = true;
    final result = await openBox(context, id, replace: true, showProblems: false);
    // After BoxOpened this screen is gone. After a sign-in problem too.
    if (!mounted) return;
    setState(() {
      _opening = false;
      _sheet = switch (result) {
        BoxWasDeleted(:final box) => _Deleted(box),
        BoxNotFound() => const _NoMatch(),
        BoxLoadFailed(:final message) => message == null ? null : _Failed(message),
        BoxOpened() => null,
      };
    });
  }

  void _scanAgain() => setState(() => _sheet = null);

  /// True while a box label is held in the crosshair. Any other code is held too, but isn't a box.
  bool get _seesBox => _holding != null && boxIdFromCode(_holding!) != null;

  @override
  Widget build(BuildContext context) {
    final CameraBuilder camera = widget.camera ?? (_, onCode) => _Camera(onCode: onCode);
    final sheet = _sheet;
    return Scaffold(
      backgroundColor: AppColors.sidebar,
      body: Stack(
        children: [
          Positioned.fill(child: camera(context, _onRead)),
          IgnorePointer(
            child: Center(
              child: SizedBox(
                width: viewfinderSize,
                height: viewfinderSize,
                child: CustomPaint(
                  key: const ValueKey('viewfinder'),
                  painter: ViewfinderPainter(_seesBox ? _bright() : Colors.white),
                ),
              ),
            ),
          ),
          Positioned(left: 0, right: 0, top: 0, child: _topBar(context)),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: sheet == null ? _instructions() : _ResultSheet(sheet: sheet, onScanAgain: _scanAgain),
          ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Container(
      color: _barColor(),
      padding: EdgeInsets.fromLTRB(22, MediaQuery.paddingOf(context).top + 20, 22, 20),
      child: Row(
        children: [
          IconButton.outlined(
            icon: const Icon(Icons.arrow_back),
            color: Colors.white,
            style: IconButton.styleFrom(side: const BorderSide(color: Colors.white, width: 2)),
            onPressed: () => Navigator.maybePop(context),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Text('Scan', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  /// The bar at the bottom while scanning: what to do, centered, with the hold filling along its top edge.
  Widget _instructions() {
    return Container(
      color: _barColor(),
      child: SafeArea(
        top: false,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 26),
              child: Center(
                heightFactor: 1,
                child: Text(
                  _holding == null ? 'Point the camera at a box label' : 'Hold steady',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: AnimatedBuilder(
                animation: _hold,
                builder: (context, _) => LinearProgressIndicator(
                  key: const ValueKey('hold'),
                  value: _hold.value,
                  minHeight: 4,
                  color: _bright(),
                  backgroundColor: Colors.transparent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The dark see-through bars at the top and bottom, over the camera: the theme's darkest color
Color _barColor() => AppColors.sidebar.withValues(alpha: 0.82);

/// The crosshair and hold bar while a box label is held: the theme's second-lightest color (Rift's tan, Nord's frost,
/// Core's lilac), the brightest that still stands out on a camera picture.
Color _bright() => AppColors.logo.band3;

/// The sheet after a scan that didn't open a box (05b, 05c, or a failed load), with Back and Scan again.
class _ResultSheet extends StatelessWidget {
  final _Sheet sheet;
  final VoidCallback onScanAgain;

  const _ResultSheet({required this.sheet, required this.onScanAgain});

  @override
  Widget build(BuildContext context) {
    final (title, message) = switch (sheet) {
      _NoMatch() => (
          'No box matches this code',
          'This QR code is not an IMP box label, or the box was permanently deleted. Check the label and try again.',
        ),
      _Deleted(:final box) => (
          'Box ${boxNumber(box.id)} was deleted',
          'This box was deleted by an employee on ${_date(box.deletedAt!)}. '
              'It will be hidden until it is restored by the Master Account.',
        ),
      _Failed(message: final sentence) => ("Couldn't open the box", sentence),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(30, 24, 30, 26),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.ink, width: 2)),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline, size: 26, color: AppColors.ink),
                const SizedBox(width: 10),
                Expanded(child: Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
              ],
            ),
            const SizedBox(height: 10),
            Text(message, style: const TextStyle(fontSize: 14.5, height: 1.5)),
            const SizedBox(height: 16),
            Row(
              children: [
                SecondaryButton('Back', expand: false, onPressed: () => Navigator.maybePop(context)),
                const SizedBox(width: 10),
                PrimaryButton('Scan again', expand: false, onPressed: onScanAgain),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A date as MM/DD/YY in the tablet's time zone, like the Box page.
String _date(DateTime d) {
  final local = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.month)}/${two(local.day)}/${two(local.year % 100)}';
}

/// The tablet's camera, reading QR codes only. Asks for camera access the first time.
class _Camera extends StatefulWidget {
  final void Function(String code) onCode;

  const _Camera({required this.onCode});

  @override
  State<_Camera> createState() => _CameraState();
}

class _CameraState extends State<_Camera> {
  // Normal speed reads a code in view about every 0.25 seconds, which keeps a held code's hold going
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 250,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Only codes inside the crosshair are read. The camera fills the screen, so the crosshair is in its middle.
    return LayoutBuilder(builder: (context, constraints) => _scanner(viewfinderRect(constraints.biggest)));
  }

  Widget _scanner(Rect window) {
    return MobileScanner(
      controller: _controller,
      scanWindow: window,
      onDetect: (capture) {
        for (final barcode in capture.barcodes) {
          final code = barcode.rawValue;
          if (code != null) {
            widget.onCode(code);
            return;
          }
        }
      },
      errorBuilder: (context, error) => _CameraProblem(
        error.errorCode == MobileScannerErrorCode.permissionDenied
            ? 'IMP needs the camera to scan labels. Allow camera access in the tablet settings, then try again.'
            : 'The camera could not start. Close this screen and try again.',
      ),
    );
  }
}

/// Shown in place of the camera when it can't start.
class _CameraProblem extends StatelessWidget {
  final String message;

  const _CameraProblem(this.message);

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.panel,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.no_photography_outlined, size: 40, color: AppColors.ink3),
                const SizedBox(height: 12),
                Text(message, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: AppColors.ink2)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The four corners in the middle of the screen that show where to hold the label, in [color].
class ViewfinderPainter extends CustomPainter {
  final Color color;
  const ViewfinderPainter(this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 60.0;
    canvas.drawPath(Path()..moveTo(0, l)..lineTo(0, 0)..lineTo(l, 0), paint);
    canvas.drawPath(Path()..moveTo(s.width - l, 0)..lineTo(s.width, 0)..lineTo(s.width, l), paint);
    canvas.drawPath(Path()..moveTo(0, s.height - l)..lineTo(0, s.height)..lineTo(l, s.height), paint);
    canvas.drawPath(Path()..moveTo(s.width - l, s.height)..lineTo(s.width, s.height)..lineTo(s.width, s.height - l), paint);
  }

  @override
  bool shouldRepaint(ViewfinderPainter oldDelegate) => oldDelegate.color != color;
}
