import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imp_app/appearance.dart';
import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/common.dart';
import 'package:imp_app/widgets/rift_logo.dart';

// The logo at the top of the setup and sign-in screens: the Rift logo with its name, in the signed-out Rift colors.

void main() {
  setUp(appearance.reset);

  testWidgets('Is the Rift logo with its name, with no box around it, and draws without errors', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: buildTheme(appearance.theme), home: const Scaffold(body: Center(child: Logo()))));

    expect(find.text('IMP'), findsNothing);
    expect(tester.widget<RiftLogo>(find.byType(RiftLogo)).withName, isTrue);
    expect(find.ancestor(of: find.byType(RiftLogo), matching: find.byType(Container)), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('The setup and sign-in screens have the sidebar color behind them', (tester) async {
    expect(AppColors.sidebar, AppPalette.rift.sidebar, reason: 'no one is signed in, so the app is Rift');
  });

  testWidgets('The name version keeps the template shape, wider than it is tall', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: RiftLogo(width: 166.4, withName: true)),
    ));

    // TEXT_logo.svg's viewBox is 1664 by 843
    final size = tester.getSize(find.byType(CustomPaint).last);
    expect(size.width, 166.4);
    expect(size.height, closeTo(84.3, 0.001));
  });
}
