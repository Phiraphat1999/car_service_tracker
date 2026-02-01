import 'package:cloud_firestore/cloud_firestore.dart';

class CarPart {
  final String id;
  final String name;
  final String category;

  final String? brand;
  final String? serialNumber;
  final String? purchasedFrom;

  final double partCost;
  final double laborCost;

  final DateTime installedAt;
  final int installedOdo;

  final int? intervalKm;
  final int? intervalMonths;

  final String? note;
  final List<String> photos;

  final DateTime createdAt;
  final DateTime updatedAt;

  CarPart({
    required this.id,
    required this.name,
    required this.category,
    required this.partCost,
    required this.laborCost,
    required this.installedAt,
    required this.installedOdo,
    required this.photos,
    required this.createdAt,
    required this.updatedAt,
    this.brand,
    this.serialNumber,
    this.purchasedFrom,
    this.intervalKm,
    this.intervalMonths,
    this.note,
  });

  double get totalCost => partCost + laborCost;

  DateTime? get nextDueDate {
    if (intervalMonths == null) return null;
    final m = intervalMonths!;
    final y = installedAt.year + ((installedAt.month - 1 + m) ~/ 12);
    final mo = ((installedAt.month - 1 + m) % 12) + 1;
    final d = installedAt.day;
    final lastDay = DateTime(y, mo + 1, 0).day;
    return DateTime(y, mo, d > lastDay ? lastDay : d);
  }

  int? get nextDueOdo => intervalKm == null ? null : installedOdo + intervalKm!;

  factory CarPart.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CarPart(
      id: doc.id,
      name: (data['name'] ?? '').toString(),
      category: (data['category'] ?? 'other').toString(),
      brand: data['brand']?.toString(),
      serialNumber: data['serialNumber']?.toString(),
      purchasedFrom: data['purchasedFrom']?.toString(),
      partCost: (data['partCost'] ?? 0).toDouble(),
      laborCost: (data['laborCost'] ?? 0).toDouble(),
      installedAt: (data['installedAt'] as Timestamp).toDate(),
      installedOdo: (data['installedOdo'] ?? 0) as int,
      intervalKm: data['intervalKm'] == null
          ? null
          : (data['intervalKm'] as num).toInt(),
      intervalMonths: data['intervalMonths'] == null
          ? null
          : (data['intervalMonths'] as num).toInt(),
      note: data['note']?.toString(),
      photos: (data['photos'] as List?)?.map((e) => e.toString()).toList() ?? [],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'brand': brand,
        'serialNumber': serialNumber,
        'purchasedFrom': purchasedFrom,
        'partCost': partCost,
        'laborCost': laborCost,
        'installedAt': Timestamp.fromDate(installedAt),
        'installedOdo': installedOdo,
        'intervalKm': intervalKm,
        'intervalMonths': intervalMonths,
        'note': note,
        'photos': photos,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };
}
