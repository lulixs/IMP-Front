import 'box.dart';

/// The reply from GET /api/alerts (IMP-Back docs/api/alerts.md): the threshold, and every box stored too long,
/// oldest first.
class AlertList {
  final int alertThresholdDays;
  final List<Box> boxes;

  const AlertList({required this.alertThresholdDays, required this.boxes});

  factory AlertList.fromJson(Map<String, dynamic> json) => AlertList(
        alertThresholdDays: json['alertThresholdDays'] as int,
        boxes: [for (final b in json['boxes'] as List) Box.fromJson(b as Map<String, dynamic>)],
      );
}
