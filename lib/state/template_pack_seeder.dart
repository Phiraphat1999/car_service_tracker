import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import '../data/db/app_db.dart';

class TemplatePackSeeder {
  const TemplatePackSeeder();

  Future<void> seedFromAssetIfNeeded(String assetPath) async {
    final db = await AppDb.instance.database;

    final raw = await rootBundle.loadString(assetPath);
    final jsonMap = jsonDecode(raw) as Map<String, dynamic>;

    final carModelKey = jsonMap['carModelKey'] as String;
    final templates = (jsonMap['templates'] as List).cast<Map<String, dynamic>>();

    // กัน seed ซ้ำ
    final existing = Sqflite.firstIntValue(await db.rawQuery(
      "SELECT COUNT(*) FROM service_templates WHERE carModelKey = ?",
      [carModelKey],
    ));
    if ((existing ?? 0) > 0) return;

    final batch = db.batch();
    for (final t in templates) {
      batch.insert('service_templates', {
        'carModelKey': carModelKey,
        'title': t['title'] as String,
        'category': t['category'] as String,
        'intervalKm': t['intervalKm'],     // อาจเป็น null
        'intervalDays': t['intervalDays'], // อาจเป็น null
        'isDefault': 1,
      });
    }
    await batch.commit(noResult: true);
  }
}
