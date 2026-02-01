import 'package:firebase_auth/firebase_auth.dart';
import 'package:workmanager/workmanager.dart';

import '../cache/active_car_cache.dart';
import '../cache/odo_cache.dart';

class PrimaryCarService {
  static Future<String?> getPrimaryCarId() async {
    final (_, carId, _) = await ActiveCarCache.get();
    return carId;
  }

  static Future<void> setPrimaryCar({
    required String carId,
    required String carName,
    required int currentOdo,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await ActiveCarCache.set(uid: uid, carId: carId, carName: carName);
    await OdoCache.setCurrentOdo(int.parse(carId), currentOdo);

    // worker uses cache; no inputData needed
    await Workmanager().registerPeriodicTask(
      'parts_daily_check',
      'parts_daily_check',
      frequency: const Duration(hours: 24),
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }
}
