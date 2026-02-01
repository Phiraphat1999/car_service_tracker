import '../db/app_db.dart';

class PackRepository {
  Future<List<Map<String, Object?>>> getTemplatesPreview(String carModelKey) async {
    final db = await AppDb.instance.database;
    return db.query(
      'service_templates',
      columns: ['id', 'title', 'category', 'intervalKm', 'intervalDays'],
      where: 'carModelKey = ?',
      whereArgs: [carModelKey],
      orderBy: 'category ASC, title ASC',
    );
  }

  Future<Map<String, int>> getCategoryCounts(String carModelKey) async {
    final db = await AppDb.instance.database;
    final rows = await db.rawQuery('''
      SELECT category, COUNT(*) as cnt
      FROM service_templates
      WHERE carModelKey = ?
      GROUP BY category
    ''', [carModelKey]);

    final map = <String, int>{};
    for (final r in rows) {
      map[r['category'] as String] = (r['cnt'] as int);
    }
    return map;
  }
}
