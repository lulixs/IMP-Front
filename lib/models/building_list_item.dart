class BuildingListItem {
  final int id;
  final String name;
  final int activeBoxCount;
  final int deletedBoxCount;

  const BuildingListItem({
    required this.id,
    required this.name,
    required this.activeBoxCount,
    required this.deletedBoxCount
  });

  factory BuildingListItem.fromJson(Map<String, dynamic> json) {
    return BuildingListItem(
      id: json["id"] as int,
      name: json["name"] as String,
      activeBoxCount: json["activeBoxCount"] as int,
      deletedBoxCount: json["deletedBoxCount"] as int,
    );
  }

  // Grey line on card "23 boxes (1 deleted)"
    String get boxCountText {
      final total = activeBoxCount + deletedBoxCount;
      final boxes = total == 1 ? '1 box' : '$total boxes';
      return deletedBoxCount == 0 ? boxes : '$boxes ($deletedBoxCount deleted)';
    }
}