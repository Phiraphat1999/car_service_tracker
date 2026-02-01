import '../db/app_db.dart';
import '../models/car.dart';

class CarRepository {
  Future<int> insertCar(Car car) async {
    final db = await AppDb.instance.database;
    return db.insert('cars', car.toMap());
  }

  Future<List<Car>> getCars() async {
    final db = await AppDb.instance.database;
    final rows = await db.query('cars', orderBy: 'createdAt DESC');
    return rows.map((e) => Car.fromMap(e)).toList();
  }

  Future<Car?> getCarById(int id) async {
    final db = await AppDb.instance.database;
    final rows = await db.query(
      'cars',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Car.fromMap(rows.first);
  }

  Future<void> updateCarOdo({required int carId, required int newOdo}) async {
    final db = await AppDb.instance.database;
    await db.update(
      'cars',
      {'currentOdo': newOdo},
      where: 'id = ?',
      whereArgs: [carId],
    );
  }

  Future<void> updateCar(Car car) async {
    final db = await AppDb.instance.database;
    await db.update(
      'cars',
      car.toMap(),
      where: 'id = ?',
      whereArgs: [car.id],
    );
  }
}
