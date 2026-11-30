import 'package:flutter_test/flutter_test.dart';

import 'package:imp_app/models/box_query.dart';

void main() {
  String sent(String search) => Uri.parse(BoxQuery(search: search).path).queryParameters['search'] ?? '';

  group('box number search', () {
    test('leading zeros are dropped', () {
      expect(sent('0012'), '12');
      expect(sent('#0012'), '#12');
      expect(sent(' 0012 '), '12');
    });

    test('a number without zeros is unchanged', () {
      expect(sent('12'), '12');
      expect(sent('#12'), '#12');
      expect(sent('120'), '120');
    });

    test('all zeros keeps one zero', () {
      expect(sent('000'), '0');
    });

    test('0012 and 12 send the same request', () {
      expect(const BoxQuery(search: '0012'), const BoxQuery(search: '12'));
    });

    test('category text is unchanged', () {
      expect(sent('coats'), 'coats');
      expect(sent('007 coats'), '007 coats');
    });
  });
}
