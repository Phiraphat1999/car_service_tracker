import 'dart:convert';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;

import '../main.dart';
import '../ui/parts/part_detail_screen.dart';
import '../ui/screens/calendar_screen.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static final NotificationService instance = NotificationService._();

  NotificationService._();

  static Future<void> init() async {
    return instance._init();
  }

  Future<void> _init() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Bangkok'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: android);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (resp) {
        final payload = resp.payload;
        if (payload == null || payload.isEmpty) return;
        _handlePayload(payload);
      },
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    final launchPayload = launchDetails?.notificationResponse?.payload;
    if (launchPayload != null && launchPayload.isNotEmpty) {
      _handlePayload(launchPayload);
    }

    // Android 13+ ต้องขอ permission
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static void _handlePayload(String payload) {
    final nav = appNavKey.currentState;
    if (nav == null) return;

    final data = jsonDecode(payload) as Map<String, dynamic>;
    final type = data['type'] as String?;

    if (type == 'part_due') {
      nav.push(
        MaterialPageRoute(
          builder: (_) => PartDetailScreen(
            carId: data['carId']?.toString() ?? '',
            partId: data['partId']?.toString() ?? '',
            currentOdo: (data['currentOdo'] as int?) ?? 0,
            carName: data['carName']?.toString() ?? 'รถของคุณ',
          ),
        ),
      );
    } else if (type == 'calendar_day') {
      final dayStr = data['day'] as String?;
      final day = dayStr == null ? null : DateTime.tryParse(dayStr);
      nav.push(
        MaterialPageRoute(
          builder: (_) => CalendarScreen(initialDay: day),
        ),
      );
    }
  }

  static int _id(int docId, String tag) {
    // ทำให้ id ไม่ชนกัน
    // docId: 1.., tag: before/after
    return (docId * 10) + (tag == 'before' ? 1 : 2);
  }

  static Future<void> scheduleDocReminders({
    required int docId,
    required String title,
    required DateTime expiryDate,
    int daysBefore = 30,
    int daysAfter = 90,
    required String typeLabel, // ภาษี / พ.ร.บ. / ประกัน
    required int hour, // 9
    required int minute, // 0
  }) async {
    // ยกเลิกของเดิมก่อน กันซ้อน
    await cancelDocReminders(docId);

    final before = expiryDate.subtract(Duration(days: daysBefore));
    final after = expiryDate.add(Duration(days: daysAfter));

    Future<void> schedule(DateTime dt, int id, String body) async {
      // ถ้าวันเวลาผ่านไปแล้ว ไม่ต้องตั้ง
      final target = DateTime(dt.year, dt.month, dt.day, hour, minute);
      if (target.isBefore(DateTime.now())) return;

      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(target, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'car_docs_channel',
            'Car Documents',
            channelDescription: 'Reminders for tax/prb/insurance',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: null,
      );
    }

    await schedule(
      before,
      _id(docId, 'before'),
      '$typeLabel ใกล้หมดอายุในอีก $daysBefore วัน',
    );

    await schedule(
      after,
      _id(docId, 'after'),
      '$typeLabel หมดอายุเกิน $daysAfter วันแล้ว (รีบจัดการ)',
    );
  }

  static Future<void> cancelDocReminders(int docId) async {
    await _plugin.cancel(_id(docId, 'before'));
    await _plugin.cancel(_id(docId, 'after'));
  }

  static int _partId(String partId) {
    // hash + partId ให้ id ไม่ซ้ำกัน
    final h = partId.hashCode & 0x3fffffff;
    return 1000000000 + h; // < 2^31
  }

  static Future<void> schedulePartReminder({
    required String partId,
    required String title,
    required String body,
    required DateTime targetDate,
    required int hour,
    required int minute,
  }) async {
    await cancelPartReminder(partId);

    final now = DateTime.now();
    var target = DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
      hour,
      minute,
    );

    if (target.isBefore(now)) {
      final today = DateTime(now.year, now.month, now.day, hour, minute);
      target = today.isBefore(now) ? today.add(const Duration(days: 1)) : today;
    }

    await _plugin.zonedSchedule(
      _partId(partId),
      title,
      body,
      tz.TZDateTime.from(target, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'car_parts_channel',
          'Car Parts',
          channelDescription: 'Reminders for part replacements',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: null,
    );
  }

  static Future<void> cancelPartReminder(String partId) async {
    await _plugin.cancel(_partId(partId));
  }

  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'car_general_channel',
          'Car Notifications',
          channelDescription: 'General notifications',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: payload,
    );
  }

  Future<void> scheduleAt9AM({
    required int id,
    required DateTime date,
    required String title,
    required String body,
    String? payload,
  }) async {
    final target = DateTime(date.year, date.month, date.day, 9, 0);
    if (target.isBefore(DateTime.now())) return;

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(target, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'car_parts_channel',
          'Car Parts',
          channelDescription: 'Reminders for part replacements',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: null,
      payload: payload,
    );
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

}
