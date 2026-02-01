import 'maintenance_status.dart';

class MaintenanceEngine {
  // แนะนำ: Soon threshold เป็น 0.9 (90%)
  static const double soonThreshold = 0.9;

  static double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

  static ItemProgress compute({
    required String title,
    required String category,
    required int currentOdo,
    required int lastOdo,
    required DateTime? lastDate,
    required int? intervalKm,
    required int? intervalDays,
  }) {
    double kmProg = 0;
    if (intervalKm != null && intervalKm > 0) {
      kmProg = (currentOdo - lastOdo) / intervalKm;
    }

    double dayProg = 0;
    if (intervalDays != null && intervalDays > 0 && lastDate != null) {
      final days = DateTime.now().difference(lastDate).inDays;
      dayProg = days / intervalDays;
    }

    final prog = _clamp01([kmProg, dayProg].reduce((a, b) => a > b ? a : b));

    final status = (prog >= 1.0)
        ? DueStatus.overdue
        : (prog >= soonThreshold)
            ? DueStatus.soon
            : DueStatus.ok;

    return ItemProgress(
      title: title,
      category: category,
      status: status,
      progress: prog,
    );
  }
}
