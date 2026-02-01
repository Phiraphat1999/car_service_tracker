import 'package:shared_preferences/shared_preferences.dart';

class OdoCache {
  static String _key(int carId) => 'car_${carId}_currentOdo';

  static Future<void> setCurrentOdo(int carId, int odo) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setInt(_key(carId), odo);
  }

  static Future<int?> getCurrentOdo(int carId) async {
    final sp = await SharedPreferences.getInstance();
    return sp.getInt(_key(carId));
  }
}
