import '../db/app_db.dart';
import '../models/service_log.dart';
import '../models/service_template.dart';

class ServiceRepository {
Future<List<ServiceTemplate>> getTemplatesByCarModelKey(String carModelKey) async {
  final db = await AppDb.instance.database;
  final rows = await db.query(
    'service_templates',
    where: 'carModelKey = ?',
    whereArgs: [carModelKey],
    orderBy: 'category ASC, title ASC',
  );
  return rows.map((e) => ServiceTemplate.fromMap(e)).toList();
}


  Future<Map<int, Map<String, Object?>>> getLatestLogsByTemplate(int carId) async {
    final db = await AppDb.instance.database;

    // latest log per template for a car
    final rows = await db.rawQuery('''
      SELECT l.*
      FROM service_logs l
      INNER JOIN (
        SELECT templateId, MAX(dateAtService) AS maxDate
        FROM service_logs
        WHERE carId = ?
        GROUP BY templateId
      ) x
      ON l.templateId = x.templateId AND l.dateAtService = x.maxDate
      WHERE l.carId = ?
    ''', [carId, carId]);

    final map = <int, Map<String, Object?>>{};
    for (final r in rows) {
      map[r['templateId'] as int] = r;
    }
    return map;
  }

  Future<int> insertLog(ServiceLog log) async {
    final db = await AppDb.instance.database;
    return db.insert('service_logs', log.toMap());
  }

  Future<List<Map<String, Object?>>> getHistory(int carId) async {
    final db = await AppDb.instance.database;
    return db.rawQuery('''
      SELECT l.*, t.title AS templateTitle, t.category AS category
      FROM service_logs l
      JOIN service_templates t ON t.id = l.templateId
      WHERE l.carId = ?
      ORDER BY l.dateAtService DESC
    ''', [carId]);
  }

  Future<void> insertLogPhotos(int logId, List<String> paths) async {
    if (paths.isEmpty) return;
    final db = await AppDb.instance.database;
    final batch = db.batch();
    final now = DateTime.now().toIso8601String();

    for (final p in paths) {
      batch.insert('service_log_photos', {
        'logId': logId,
        'path': p,
        'createdAt': now,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<String>> getPhotoPathsByLogId(int logId) async {
    final db = await AppDb.instance.database;
    final rows = await db.query(
      'service_log_photos',
      columns: ['path'],
      where: 'logId = ?',
      whereArgs: [logId],
      orderBy: 'id ASC',
    );
    return rows.map((e) => e['path'] as String).toList();
  }

  Future<int> getMaxLoggedOdo(int carId) async {
    final db = await AppDb.instance.database;
    final rows = await db.rawQuery(
      'SELECT MAX(odo) AS maxOdo FROM service_logs WHERE carId = ?',
      [carId],
    );
    final v = rows.first['maxOdo'];
    if (v == null) return 0;
    return (v as int);
  }
}
