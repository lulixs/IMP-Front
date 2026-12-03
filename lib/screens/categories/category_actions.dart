import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../models/category.dart';
import '../../models/category_list_item.dart';
import 'category_dialog.dart';

/// Opens the "New category" popup and sends `POST /api/categories` (IMP-Back docs/api/categories.md).
/// Returns the category the server made, or null if the popup was cancelled. Used by the Categories page and by
/// New Box's "+ New category" link, so both behave the same.
///
/// If the server says no (a name already taken, a blank name), the popup stays open with the sentence.
Future<Category?> showAddCategory(BuildContext context, ApiClient api, {required String screen}) {
  return showCategoryDialog<Category>(
    context,
    title: 'New category',
    confirmLabel: 'Add category',
    onSubmit: (name, symbol) async {
      final json = await api.post('/api/categories', screen: screen, body: {'name': name, 'symbol': symbol});
      try {
        return Category.fromJson(json as Map<String, dynamic>);
      } catch (e) {
        // The server answered 201, so the category exists. Saying so keeps the employee from adding it twice.
        debugPrint('New category reply could not be read: $e');
        throw ApiException(
          'The category was added, but its details could not be read. Check the list before adding it again.',
          screen: screen,
        );
      }
    },
  );
}

/// Opens the Edit popup with the category's current name and symbol and sends `PUT /api/categories/{id}`.
/// Returns true when the server saved it, or null if the popup was cancelled.
Future<bool?> showEditCategory(BuildContext context, ApiClient api, CategoryListItem category, {required String screen}) {
  return showCategoryDialog<bool>(
    context,
    title: 'Edit category',
    confirmLabel: 'Save changes',
    initialName: category.name,
    initialSymbol: category.symbol,
    onSubmit: (name, symbol) async {
      // The server needs the symbol even when it hasn't changed. Null removes it.
      await api.put('/api/categories/${category.id}', screen: screen, body: {'name': name, 'symbol': symbol});
      return true;
    },
  );
}
