import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../data/models/service_log.dart';
import '../data/models/service_template.dart';
import '../data/repositories/service_repository.dart';
import '../domain/maintenance_engine.dart';
import '../domain/maintenance_status.dart';
import '../models/car_part.dart';
import '../notifications/notification_service.dart';
import '../parts/parts_reminder_engine.dart';

export '../domain/maintenance_status.dart' show DueStatus;

class ServiceStatusRow {
  final ServiceTemplate template;
  final DueStatus status;
  final int? dueOdo;
  final DateTime? dueDate;
  final int? lastOdo;
  final DateTime? lastDate;

  ServiceStatusRow({
    required this.template,
    required this.status,
    required this.dueOdo,
    required this.dueDate,
    required this.lastOdo,
    required this.lastDate,
  });
}

class ServiceProvider extends ChangeNotifier {
  final ServiceRepository repo;
  ServiceProvider(this.repo);
  final FirebaseAuth auth = FirebaseAuth.instance;

  bool loading = false;
  List<ServiceStatusRow> rows = [];
  List<ServiceLog> logs = [];
  List<ItemProgress> currentCarProgress = [];
  List<CarPart> parts = [];
  bool partsLoading = false;
  int? _currentCarId;
  int? _currentCarOdo;
  String? _currentCarName;
  List<ServiceLog> _partEvents = [];

  Map<DateTime, List<ServiceLog>> get calendarEvents {
    final Map<DateTime, List<ServiceLog>> map = {};
    for (final log in logs) {
      final d = log.dateAtService; // ใช้ field จริง
      final day = DateTime(d.year, d.month, d.day);
      map.putIfAbsent(day, () => []).add(log);
    }
    for (final log in _partEvents) {
      final d = log.dateAtService;
      final day = DateTime(d.year, d.month, d.day);
      map.putIfAbsent(day, () => []).add(log);
    }
    return map;
  }


  Future<void> loadParts(
    String carId, {
    required int currentOdo,
    required String carName,
  }) async {
    partsLoading = true;
    notifyListeners();
    _currentCarName = carName;
    _currentCarOdo = currentOdo;
    _currentCarId = int.tryParse(carId);
    final uid = auth.currentUser!.uid;

    final snap = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cars')
        .doc(carId)
        .collection('parts')
        .orderBy('installedAt', descending: true)
        .get();

    parts = snap.docs.map((d) => CarPart.fromDoc(d)).toList();

    await PartsReminderEngine.scheduleDateBased(
      carId: carId,
      carName: carName,
      parts: parts,
    );

    await PartsReminderEngine.checkOdoBasedNow(
      carId: carId,
      carName: carName,
      currentOdo: currentOdo,
      parts: parts,
    );

    rebuildCalendarEvents(currentOdo: currentOdo, carId: carId);
    partsLoading = false;
    notifyListeners();
  }

  Future<void> addPart(String carId, CarPart part) async {
    final uid = auth.currentUser!.uid;
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cars')
        .doc(carId)
        .collection('parts');

    await ref.add(part.toMap());
    if (_currentCarOdo != null && _currentCarName != null) {
      await loadParts(
        carId,
        currentOdo: _currentCarOdo!,
        carName: _currentCarName!,
      );
    }
  }


  Future<void> updatePart(String carId, CarPart part) async {
    final uid = auth.currentUser!.uid;
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cars')
        .doc(carId)
        .collection('parts')
        .doc(part.id);

    await ref.update(part.toMap());
    if (_currentCarOdo != null && _currentCarName != null) {
      await loadParts(
        carId,
        currentOdo: _currentCarOdo!,
        carName: _currentCarName!,
      );
    }
  }

  Future<void> deletePart(String carId, String partId) async {
    final uid = auth.currentUser!.uid;
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cars')
        .doc(carId)
        .collection('parts')
        .doc(partId);

    await ref.delete();
    if (_currentCarOdo != null && _currentCarName != null) {
      await loadParts(
        carId,
        currentOdo: _currentCarOdo!,
        carName: _currentCarName!,
      );
    }
  }


  Future<String> uploadPartPhoto({
    required String carId,
    required String partId,
    required XFile file,
  }) async {
    final uid = auth.currentUser!.uid;

    final ext = p.extension(file.path).toLowerCase();
    final fileName = '${const Uuid().v4()}$ext';
    final ref = FirebaseStorage.instance
        .ref()
        .child('users/$uid/cars/$carId/parts/$partId/$fileName');

    final meta = SettableMetadata(contentType: _guessContentType(ext));
    await ref.putFile(File(file.path), meta);

    return await ref.getDownloadURL();
  }

  String _guessContentType(String ext) {
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.webp':
        return 'image/webp';
      default:
        return 'application/octet-stream';
    }
  }

  Future<void> addPhotoToPart({
    required String carId,
    required String partId,
    required String url,
  }) async {
    final uid = auth.currentUser!.uid;
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cars')
        .doc(carId)
        .collection('parts')
        .doc(partId);

    await ref.update({
      'photos': FieldValue.arrayUnion([url]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (_currentCarOdo != null && _currentCarName != null) {
      await loadParts(
        carId,
        currentOdo: _currentCarOdo!,
        carName: _currentCarName!,
      );
    }
  }

  Future<void> removePhotoFromPart({
    required String carId,
    required String partId,
    required String url,
  }) async {
    final uid = auth.currentUser!.uid;
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cars')
        .doc(carId)
        .collection('parts')
        .doc(partId);

    await ref.update({
      'photos': FieldValue.arrayRemove([url]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (_currentCarOdo != null && _currentCarName != null) {
      await loadParts(
        carId,
        currentOdo: _currentCarOdo!,
        carName: _currentCarName!,
      );
    }
  }



  DueStatus partStatus(CarPart p, int currentOdo) {
    final nextOdo = p.nextDueOdo;
    if (nextOdo == null) return DueStatus.ok;

    if (currentOdo >= nextOdo) return DueStatus.overdue;

    final interval = p.intervalKm ?? 0;
    final remaining = nextOdo - currentOdo;
    final soonByPercent = interval > 0 && remaining <= (interval * 0.1);
    final soonByFixed = remaining <= 1000;

    return (soonByPercent || soonByFixed) ? DueStatus.soon : DueStatus.ok;
  }

  double partProgress(CarPart p, int currentOdo) {
    final nextOdo = p.nextDueOdo;
    if (nextOdo == null) return 0;
    final span = (nextOdo - p.installedOdo).clamp(1, 1 << 30);
    final used = (currentOdo - p.installedOdo).clamp(0, span);
    return used / span;
  }


  DateTime _partEventDate(CarPart p, DueStatus status) {
    final now = DateTime.now();
    final due = p.nextDueDate;
    if (due == null) return now;
    if (status == DueStatus.overdue && due.isBefore(now)) return now;
    return due;
  }


  String _partCalendarCategory(String raw) {
    const allowed = {
      'fluids',
      'filters',
      'diesel',
      'tires',
      'safety',
      'electrical',
      'other',
    };
    return allowed.contains(raw) ? raw : 'other';
  }


  void _buildPartEvents(int currentOdo) {
    final out = <ServiceLog>[];
    for (final p in parts) {
      final status = partStatus(p, currentOdo);
      final hasDate = p.nextDueDate != null;
      if (!hasDate && status == DueStatus.ok) continue;

      final eventDate = hasDate ? p.nextDueDate! : DateTime.now();
      final odo = p.nextDueOdo ?? p.installedOdo;

      out.add(
        ServiceLog(
          id: null,
          carId: _currentCarId ?? 0,
          templateId: -1,
          odoAtService: odo,
          dateAtService: eventDate,
          cost: p.totalCost,
          title: p.name,
          category: 'parts',
          status: status.name,
          shopName: p.purchasedFrom,
          note: p.note,
        ),
      );
    }
    _partEvents = out;
  }

  void rebuildCalendarEvents({
    required int currentOdo,
    required String carId,
  }) {
    _currentCarId ??= int.tryParse(carId);
    _currentCarOdo = currentOdo;
    _buildPartEvents(currentOdo);
  }

  Future<void> _syncPartNotifications(int currentOdo) async {
    final futures = <Future<void>>[];
    for (final p in parts) {
      final status = partStatus(p, currentOdo);
      if (status == DueStatus.ok) {
        futures.add(NotificationService.cancelPartReminder(p.id));
        continue;
      }

      final eventDate = _partEventDate(p, status);
      final body = status == DueStatus.overdue
          ? '?????? ${p.name} ?????????????'
          : '?????? ${p.name} ????????????';

      futures.add(
        NotificationService.schedulePartReminder(
          partId: p.id,
          title: '?????????????',
          body: body,
          targetDate: eventDate,
          hour: 9,
          minute: 0,
        ),
      );
    }
    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }

  Future<void> loadDashboard({
    required int carId,
    required int currentOdo,
    required String carModelKey,
    required String carName,
  }) async {
    _currentCarId = carId;
    _currentCarOdo = currentOdo;
    _currentCarName = carName;
    loading = true;
    notifyListeners();

    final templates = await repo.getTemplatesByCarModelKey(carModelKey);
    final latestLogs = await repo.getLatestLogsByTemplate(carId);
    final historyRows = await repo.getHistory(carId);
    logs = historyRows.map(ServiceLog.fromMap).toList();

    final now = DateTime.now();
    final out = <ServiceStatusRow>[];
    final progress = <ItemProgress>[];

    for (final t in templates) {
      final log = latestLogs[t.id];

      final lastOdo = log == null ? null : (log['odoAtService'] as int);
      final lastDate = log == null ? null : DateTime.parse(log['dateAtService'] as String);

      int? dueOdo;
      DateTime? dueDate;

      if (t.intervalKm != null) {
        final base = lastOdo ?? currentOdo; // ถ้าไม่เคยทำ ใช้ currentOdo เป็น base
        dueOdo = base + t.intervalKm!;
      }
      if (t.intervalDays != null) {
        final base = lastDate ?? now; // ถ้าไม่เคยทำ ใช้วันนี้เป็น base
        dueDate = base.add(Duration(days: t.intervalDays!));
      }

      final status = _calcStatus(
        currentOdo: currentOdo,
        intervalKm: t.intervalKm,
        dueOdo: dueOdo,
        now: now,
        intervalDays: t.intervalDays,
        dueDate: dueDate,
      );

      out.add(ServiceStatusRow(
        template: t,
        status: status,
        dueOdo: dueOdo,
        dueDate: dueDate,
        lastOdo: lastOdo,
        lastDate: lastDate,
      ));

      progress.add(
        MaintenanceEngine.compute(
          title: t.title,
          category: t.category,
          currentOdo: currentOdo,
          lastOdo: lastOdo ?? currentOdo,
          lastDate: lastDate,
          intervalKm: t.intervalKm,
          intervalDays: t.intervalDays,
        ),
      );
    }

    rows = out;
    currentCarProgress = progress;

    await loadParts(
      carId.toString(),
      currentOdo: currentOdo,
      carName: carName,
    );
    await _syncPartNotifications(currentOdo);

    loading = false;
    notifyListeners();
  }

  DueStatus _calcStatus({
    required int currentOdo,
    required int? intervalKm,
    required int? dueOdo,
    required DateTime now,
    required int? intervalDays,
    required DateTime? dueDate,
  }) {
    // km rule
    DueStatus kmStatus = DueStatus.ok;
    if (intervalKm != null && dueOdo != null) {
      if (currentOdo >= dueOdo) {
        kmStatus = DueStatus.overdue;
      } else {
        final remaining = dueOdo - currentOdo;
        final soonThreshold = (intervalKm * 0.1).round();
        final threshold = (soonThreshold > 500) ? soonThreshold : 500;
        if (remaining <= threshold) kmStatus = DueStatus.soon;
      }
    }

    // day rule
    DueStatus dayStatus = DueStatus.ok;
    if (intervalDays != null && dueDate != null) {
      if (!now.isBefore(dueDate)) {
        dayStatus = DueStatus.overdue;
      } else {
        final remainingDays = dueDate.difference(now).inDays;
        if (remainingDays <= 30) dayStatus = DueStatus.soon;
      }
    }

    // ถ้ามีทั้งคู่ ให้เอาสถานะที่ "แย่กว่า"
    int rank(DueStatus s) => s == DueStatus.ok ? 0 : (s == DueStatus.soon ? 1 : 2);
    return rank(kmStatus) >= rank(dayStatus) ? kmStatus : dayStatus;
  }
}
