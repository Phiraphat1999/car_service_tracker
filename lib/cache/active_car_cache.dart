import 'package:shared_preferences/shared_preferences.dart';

class ActiveCarCache {
  static const _kCarId = 'active_car_id';
  static const _kCarName = 'active_car_name';
  static const _kUid = 'active_uid';

  static Future<void> set({
    required String uid,
    required String carId,
    required String carName,
  }) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kUid, uid);
    await sp.setString(_kCarId, carId);
    await sp.setString(_kCarName, carName);
  }

  static Future<(String? uid, String? carId, String? carName)> get() async {
    final sp = await SharedPreferences.getInstance();
    return (
      sp.getString(_kUid),
      sp.getString(_kCarId),
      sp.getString(_kCarName),
    );
  }
}
