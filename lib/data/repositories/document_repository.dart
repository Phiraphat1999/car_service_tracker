import '../db/app_db.dart';
import '../models/car_document.dart';

class DocumentRepository {
  Future<List<CarDocument>> getByCar(int carId) async {
    final db = await AppDb.instance.database;
    final rows = await db.query(
      'car_documents',
      where: 'carId = ?',
      whereArgs: [carId],
      orderBy: 'expiryDate ASC',
    );
    return rows.map(CarDocument.fromMap).toList();
  }

  Future<int> insert(CarDocument doc) async {
    final db = await AppDb.instance.database;
    return db.insert('car_documents', doc.toMap());
  }

  Future<void> update(CarDocument doc) async {
    final db = await AppDb.instance.database;
    await db.update(
      'car_documents',
      doc.toMap(),
      where: 'id = ?',
      whereArgs: [doc.id],
    );
  }

  Future<void> delete(int id) async {
    final db = await AppDb.instance.database;
    await db.delete(
      'car_documents',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
