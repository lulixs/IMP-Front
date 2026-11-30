import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:imp_app/theme.dart';
import 'package:imp_app/widgets/boxes_in_the_way.dart';

void main() {
  group('boxesInTheWay reads a 409\'s details', () {
    test('every box, in the order the server sent them', () {
      final boxes = boxesInTheWay({
        'boxes': [
          {'id': 6377, 'isDeleted': true},
          {'id': 6744, 'isDeleted': false},
        ],
      });

      expect([for (final b in boxes) (b.id, b.isDeleted)], [(6377, true), (6744, false)]);
    });

    test('no details gives an empty list', () {
      expect(boxesInTheWay(null), isEmpty);
    });

    test('details without boxes gives an empty list', () {
      expect(boxesInTheWay({'something': 'else'}), isEmpty);
    });
  });

  Future<void> show(WidgetTester tester, Widget child) {
    return tester.pumpWidget(MaterialApp(theme: buildTheme(), home: Scaffold(body: child)));
  }

  testWidgets('The list shows one row per box, active or soft-deleted (wireframe 11a)', (tester) async {
    await show(
      tester,
      const BoxesInTheWayList(boxes: [
        BoxInTheWay(id: 6411, isDeleted: false),
        BoxInTheWay(id: 6398, isDeleted: true),
      ]),
    );

    expect(find.text('Box #6411'), findsOneWidget);
    expect(find.text('Box #6398'), findsOneWidget);
    expect(find.text('active'), findsOneWidget);
    expect(find.text('soft-deleted'), findsOneWidget);
  });

  testWidgets('Every other row is shaded', (tester) async {
    await show(
      tester,
      const BoxesInTheWayList(boxes: [
        BoxInTheWay(id: 1, isDeleted: false),
        BoxInTheWay(id: 2, isDeleted: false),
        BoxInTheWay(id: 3, isDeleted: false),
      ]),
    );

    Color? shade(int id) => tester
        .widget<Container>(find.ancestor(of: find.text('Box #$id'), matching: find.byType(Container)).first)
        .color;
    expect([shade(1), shade(2), shade(3)], [AppColors.panel, null, AppColors.panel]);
  });

  testWidgets('A long list scrolls, so the popup\'s OK button stays on screen', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showBoxesInTheWayPopup(
            context,
            title: 'Old Annex cannot be removed',
            message: 'Boxes still use this building.',
            boxes: [for (var id = 1; id <= 60; id++) BoxInTheWay(id: id, isDeleted: false)],
          ),
          child: const Text('Open'),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Old Annex cannot be removed'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'no overflow');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Old Annex cannot be removed'), findsNothing);
  });
}
