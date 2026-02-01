import 'package:flutter/foundation.dart';
import '../data/models/car.dart';
import '../data/repositories/car_repository.dart';
import '../cache/odo_cache.dart';
import '../cache/car_registry_cache.dart';

typedef ReminderHook = Future<void> Function({
  required int carId,
  required int currentOdo,
});

class CarProvider extends ChangeNotifier {
  final CarRepository repo;
  final ReminderHook? reminderHook;

  CarProvider(this.repo, {this.reminderHook});

  List<Car> cars = [];
  bool loading = false;

  Future<void> loadCars() async {
    loading = true;
    notifyListeners();

    cars = await repo.getCars();
    await CarRegistryCache.setCars(
      cars
          .map((c) => {
                'carId': c.id,
                'carName': c.name,
                'currentOdo': c.currentOdo,
              })
          .toList(),
    );

    loading = false;
    notifyListeners();
  }

  Future<void> updateOdo({required int carId, required int newOdo}) async {
    await repo.updateCarOdo(carId: carId, newOdo: newOdo);
    await OdoCache.setCurrentOdo(carId, newOdo);
    if (reminderHook != null) {
      await reminderHook!(carId: carId, currentOdo: newOdo);
    }
    await loadCars();
  }

  Future<void> addCar({
    required String name,
    required String plate,
    required int currentOdo,
    required String carModelKey,
    String? photoPath,
  }) async {
    final car = Car(
      name: name,
      plate: plate,
      currentOdo: currentOdo,
      carModelKey: carModelKey,
      photoPath: photoPath,
      createdAt: DateTime.now(),
    );
    await repo.insertCar(car);
    await loadCars();
  }

  Future<void> updateCar(Car car) async {
    await repo.updateCar(car);
    await loadCars();
  }
}
