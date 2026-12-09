import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imp_app/models/box.dart';
import 'package:imp_app/screens/boxes/boxes_page.dart';
import 'package:imp_app/theme.dart';

import 'box_test_support.dart';

// The box row shared by the Boxes list and the Alerts page: a box stored too long shows its days stored in a pill
// in the alert colors, and any other box shows them as plain text.

void main() {
  Future<void> showRow(WidgetTester tester, Box box) async {
    useScreen(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(body: BoxRow(box: box, onTap: () {})),
      ),
    );
  }

  // The colored box around the days stored, or null if there is none
  Color? pillColor(WidgetTester tester, String text) {
    final pill = find.ancestor(of: find.text(text, findRichText: true), matching: find.byType(Container));
    if (pill.evaluate().isEmpty) return null;
    return (tester.widget<Container>(pill.first).decoration as BoxDecoration?)?.color;
  }

  testWidgets('A box stored too long shows its days in the alert colors', (tester) async {
    await showRow(tester, Box.fromJson({...boxJson(days: 412), 'storedTooLong': true}));

    expect(find.text('412 days stored', findRichText: true), findsOneWidget);
    expect(pillColor(tester, '412 days stored'), AppColors.alert);
  });

  testWidgets('Any other box shows its days as plain text, with no pill', (tester) async {
    await showRow(tester, box(days: 40));

    expect(find.text('40 days stored', findRichText: true), findsOneWidget);
    expect(pillColor(tester, '40 days stored'), isNot(AppColors.alert));
  });

  testWidgets('The location is the building, then the shelf letter and level as G-2', (tester) async {
    await showRow(tester, box(building: 'Warehouse', letter: 'G', level: 2));

    expect(find.text('Warehouse · G-2'), findsOneWidget);
  });

  testWidgets('One day says day, not days, in the pill too', (tester) async {
    await showRow(tester, Box.fromJson({...boxJson(days: 1), 'storedTooLong': true}));

    expect(find.text('1 day stored', findRichText: true), findsOneWidget);
  });
}
