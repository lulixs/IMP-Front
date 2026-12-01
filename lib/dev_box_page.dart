import 'package:flutter/material.dart';

import 'theme.dart';
import 'labels/box_label.dart';
import 'models/box.dart';
import 'models/building.dart';
import 'models/category.dart';
import 'screens/boxes/box_page.dart';
import 'screens/boxes/sample_box.dart';

void main() {
  final box = Box.fromJson(sampleBox);

  final categories = <Category>[];
  for (final c in sampleCategories) {
    categories.add(Category.fromJson(c));
  }

  final buildings = <Building>[];
  for (final b in sampleBuildings) {
    buildings.add(Building.fromJson(b));
  }

  runApp(MaterialApp(
    theme: buildTheme(),
    home: BoxPage(
      box: box,
      categories: categories,
      buildings: buildings,
      // Save and Delete are stand-ins with no server. They print to the terminal.
      onSave: (changes) async => debugPrint('Save: ${changes.toJson()}'),
      onDelete: () async => debugPrint('Delete box ${box.id}'),
      // Print label opens the real print dialog, so labels can be tried without the backend
      onPrint: () => printBoxLabel(box),
    ),
  ));
}