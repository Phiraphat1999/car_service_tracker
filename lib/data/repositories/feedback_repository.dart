import '../db/app_db.dart';

class FeedbackRepository {
  Future<int> insertRequest({required String type, required String message}) async {
    final db = await AppDb.instance.database;
    return db.insert('feedback_requests', {
      'createdAt': DateTime.now().toIso8601String(),
      'type': type,
      'message': message,
    });
  }

  Future<List<Map<String, Object?>>> getRequests({String? type}) async {
    final db = await AppDb.instance.database;
    return db.query(
      'feedback_requests',
      where: type == null ? null : 'type = ?',
      whereArgs: type == null ? null : [type],
      orderBy: 'createdAt DESC',
    );
  }
}
