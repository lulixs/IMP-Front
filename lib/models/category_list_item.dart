/// One category in `GET /api/categories` (IMP-Back docs/api/categories.md): the id, name and symbol that
/// [Category] has, plus how many boxes use it.
class CategoryListItem {
  final int id;
  final String name;
  final String? symbol;

  /// Boxes in this category that are not deleted. This is the number the page shows.
  final int activeBoxCount;

  /// Deleted boxes still count as using the category, so they block deleting it too.
  final int deletedBoxCount;

  const CategoryListItem({
    required this.id,
    required this.name,
    required this.symbol,
    required this.activeBoxCount,
    required this.deletedBoxCount,
  });

  /// True when any box, active or deleted, uses the category. The server refuses to delete it then (409).
  bool get inUse => activeBoxCount + deletedBoxCount > 0;

  factory CategoryListItem.fromJson(Map<String, dynamic> json) {
    return CategoryListItem(
      id: json['id'] as int,
      name: json['name'] as String,
      symbol: json['symbol'] as String?,
      activeBoxCount: json['activeBoxCount'] as int,
      deletedBoxCount: json['deletedBoxCount'] as int,
    );
  }
}
