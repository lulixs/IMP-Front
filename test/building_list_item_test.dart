import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';

import 'package:imp_app/models/building_list_item.dart';

void main() {
  // One row of GET /api/buildings (IMP-Back docs/api/buildings.md)
  const rowJson = '{ "id": 2, "name": "Old Annex", "activeBoxCount": 3, "deletedBoxCount": 2 }';

  BuildingListItem withCounts(int active, int deleted) =>
      BuildingListItem(id: 1, name: 'Back Garage', activeBoxCount: active, deletedBoxCount: deleted);

  test('fromJson reads every field', () {
    final building = BuildingListItem.fromJson(jsonDecode(rowJson));

    expect(building.id, 2);
    expect(building.name, 'Old Annex');
    expect(building.activeBoxCount, 3);
    expect(building.deletedBoxCount, 2);
  });

  test('fromJson refuses a row with a count missing', () {
    // A server that sent the wrong shape is caught here, instead of showing a wrong count.
    expect(
      () => BuildingListItem.fromJson(jsonDecode('{ "id": 2, "name": "Old Annex", "activeBoxCount": 3 }')),
      throwsA(isA<TypeError>()),
    );
  });

  group('boxCountText (the gray line on each card, wireframe 11a)', () {
    test('no boxes', () {
      expect(withCounts(0, 0).boxCountText, '0 boxes');
    });

    test('one box says "box", not "boxes"', () {
      expect(withCounts(1, 0).boxCountText, '1 box');
    });

    test('several active boxes, none deleted', () {
      expect(withCounts(11, 0).boxCountText, '11 boxes');
    });

    test('the total counts deleted boxes too, and says how many are deleted', () {
      expect(withCounts(21, 2).boxCountText, '23 boxes (2 deleted)');
    });

    test('one deleted box is still counted in the total', () {
      expect(withCounts(0, 1).boxCountText, '1 box (1 deleted)');
    });
  });
}
