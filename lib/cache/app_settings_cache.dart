import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsCache {
  static const _kNotifyPrimaryOnly = 'notify_primary_only';

  static Future<bool> getNotifyPrimaryOnly() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getBool(_kNotifyPrimaryOnly) ?? true; // default on
  }

  static Future<void> setNotifyPrimaryOnly(bool value) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_kNotifyPrimaryOnly, value);
  }
}
