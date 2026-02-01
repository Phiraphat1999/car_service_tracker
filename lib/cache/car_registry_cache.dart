import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CarRegistryCache {
  static const _k = 'car_registry_v1';

  static Future<void> setCars(List<Map<String, dynamic>> cars) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_k, jsonEncode(cars));
  }

  static Future<List<Map<String, dynamic>>> getCars() async {
    final sp = await SharedPreferences.getInstance();
    final s = sp.getString(_k);
    if (s == null || s.isEmpty) return [];
    final list = jsonDecode(s) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }
}
