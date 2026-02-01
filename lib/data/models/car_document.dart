class CarDocument {
  final int? id;
  final int carId;
  final String type; // tax, prb, insurance
  final DateTime expiryDate;
  final String? note;
  final DateTime createdAt;

  const CarDocument({
    this.id,
    required this.carId,
    required this.type,
    required this.expiryDate,
    this.note,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'carId': carId,
        'type': type,
        'expiryDate': expiryDate.toIso8601String(),
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };

  static CarDocument fromMap(Map<String, Object?> m) => CarDocument(
        id: m['id'] as int?,
        carId: m['carId'] as int,
        type: m['type'] as String,
        expiryDate: DateTime.parse(m['expiryDate'] as String),
        note: m['note'] as String?,
        createdAt: DateTime.parse(m['createdAt'] as String),
      );
}
