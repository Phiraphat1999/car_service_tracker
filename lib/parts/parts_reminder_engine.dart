import 'dart:convert';
import '../models/car_part.dart';
import '../notifications/notification_service.dart';
import '../cache/notification_log.dart';

class PartsReminderEngine {
  // policy
  static const int soonKmThreshold = 1000; // near due when remaining <= 1000 km
  static const int daysBeforeDateDue = 7; // remind 7 days before due date
  static const int daysAfterDateDue = 0; // remind on due date when 0

  static String _title(String carName) => 'อะไหล่ใกล้ถึงกำหนด • $carName';

  static Future<void> scheduleDateBased({
    required String carId,
    required String carName,
    required List<CarPart> parts,
  }) async {
    // schedule date-based reminders at 09:00
    for (final p in parts) {
      final due = p.nextDueDate;
      if (due == null) continue;

      final before = due.subtract(const Duration(days: daysBeforeDateDue));
      final today = DateTime.now();
      final t0 = DateTime(today.year, today.month, today.day);

      if (before.isAfter(t0) || NotificationLog.sameDay(before, t0)) {
        final id = _stableId(carId, p.id, 'date_before');
        final payload = jsonEncode({
          'type': 'part_due',
          'carId': carId,
          'partId': p.id,
          'currentOdo': 0,
        });
        await NotificationService.instance.scheduleAt9AM(
          id: id,
          date: before,
          title: _title(carName),
          body: 'ใกล้ถึงกำหนด: ${p.name} (ครบกำหนด ${_fmt(due)})',
          payload: payload,
        );
      }

      if (daysAfterDateDue == 0) {
        if (due.isAfter(t0) || NotificationLog.sameDay(due, t0)) {
          final id = _stableId(carId, p.id, 'date_due');
          final payload = jsonEncode({
            'type': 'part_due',
            'carId': carId,
            'partId': p.id,
            'currentOdo': 0,
          });
          await NotificationService.instance.scheduleAt9AM(
            id: id,
            date: due,
            title: _title(carName),
            body: 'ครบกำหนดวันนี้: ${p.name}',
            payload: payload,
          );
        }
      }
    }
  }

  static Future<void> checkOdoBasedNow({
    required String carId,
    required String carName,
    required int currentOdo,
    required List<CarPart> parts,
  }) async {
    // odo-based: check now and notify
    final now = DateTime.now();

    for (final p in parts) {
      final nextOdo = p.nextDueOdo;
      if (nextOdo == null) continue;

      final remaining = nextOdo - currentOdo;

      if (remaining <= 0) {
        const kind = 'due_odo_overdue';
        final last = await NotificationLog.getLastFired(carId, p.id, kind);
        if (last != null && NotificationLog.sameDay(last, now)) continue;

        final payload = jsonEncode({
          'type': 'part_due',
          'carId': carId,
          'partId': p.id,
          'currentOdo': currentOdo,
        });

        await NotificationService.instance.showNow(
          id: _stableId(carId, p.id, kind),
          title: 'อะไหล่เกินกำหนด • $carName',
          body: '${p.name} เกินกำหนดแล้ว (ครบที่ $nextOdo km, ตอนนี้ $currentOdo km)',
          payload: payload,
        );
        await NotificationLog.setLastFired(carId, p.id, kind, now);
        continue;
      }

      if (remaining <= soonKmThreshold) {
        const kind = 'due_odo_soon';
        final last = await NotificationLog.getLastFired(carId, p.id, kind);
        if (last != null && NotificationLog.sameDay(last, now)) continue;

        final payload = jsonEncode({
          'type': 'part_due',
          'carId': carId,
          'partId': p.id,
          'currentOdo': currentOdo,
        });

        await NotificationService.instance.showNow(
          id: _stableId(carId, p.id, kind),
          title: 'อะไหล่ใกล้ถึง • $carName',
          body: '${p.name} เหลืออีก ~$remaining km (ครบที่ $nextOdo km)',
          payload: payload,
        );
        await NotificationLog.setLastFired(carId, p.id, kind, now);
      }
    }
  }

  static int _stableId(String carId, String partId, String kind) {
    final s = '$carId|$partId|$kind';
    return s.hashCode & 0x7fffffff;
  }

  static String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}
