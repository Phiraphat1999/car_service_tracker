import 'package:workmanager/workmanager.dart';
import '../notifications/notification_service.dart';

// TODO: Load parts + currentOdo then decide whether to notify.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    await NotificationService.instance.showNow(
      id: 1001,
      title: 'เช็คระยะรถ',
      body: 'มีรายการใกล้ถึงกำหนดแล้ว ??',
    );

    return Future.value(true);
  });
}
