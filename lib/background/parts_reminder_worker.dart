import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:workmanager/workmanager.dart';

import '../cache/active_car_cache.dart';
import '../cache/odo_cache.dart';
import '../cache/app_settings_cache.dart';
import '../cache/car_registry_cache.dart';
import '../models/car_part.dart';
import '../notifications/notification_service.dart';
import '../parts/parts_reminder_engine.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    await Firebase.initializeApp();

    await NotificationService.instance.init();

    final notifyPrimaryOnly = await AppSettingsCache.getNotifyPrimaryOnly();

    if (notifyPrimaryOnly) {
      final (uid, carId, carName) = await ActiveCarCache.get();
      if (uid == null || carId == null) return Future.value(true);

      final odo = await OdoCache.getCurrentOdo(int.parse(carId));
      if (odo == null) return Future.value(true);

      await _checkOneCar(
        uid: uid,
        carId: carId,
        carName: carName ?? 'รถของคุณ',
        odo: odo,
      );

      return Future.value(true);
    }

    final (uid, _, _) = await ActiveCarCache.get();
    if (uid == null) return Future.value(true);

    final cars = await CarRegistryCache.getCars();
    for (final c in cars) {
      final carId = c['carId']?.toString();
      final carName = (c['carName'] as String?) ?? 'รถของคุณ';
      if (carId == null) continue;

      final odo = await OdoCache.getCurrentOdo(int.parse(carId)) ??
          (c['currentOdo'] as int?);
      if (odo == null) continue;

      await _checkOneCar(
        uid: uid,
        carId: carId,
        carName: carName,
        odo: odo,
      );
    }

    return Future.value(true);
  });
}

Future<void> _checkOneCar({
  required String uid,
  required String carId,
  required String carName,
  required int odo,
}) async {
  final snap = await FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('cars')
      .doc(carId)
      .collection('parts')
      .get();

  final parts = snap.docs.map((d) => CarPart.fromDoc(d)).toList();

  await PartsReminderEngine.checkOdoBasedNow(
    carId: carId,
    carName: carName,
    currentOdo: odo,
    parts: parts,
  );
}
