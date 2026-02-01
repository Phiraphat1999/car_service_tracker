class Car {
  final int? id;
  final String name;
  final String plate;
  final int currentOdo;
  final String carModelKey;
  final String? photoPath;
  final DateTime createdAt;

  Car({
    this.id,
    required this.name,
    required this.plate,
    required this.currentOdo,
    required this.carModelKey,
    this.photoPath,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'plate': plate,
        'currentOdo': currentOdo,
        'carModelKey': carModelKey,
        'photoPath': photoPath,
        'createdAt': createdAt.toIso8601String(),
      };

  static Car fromMap(Map<String, Object?> map) => Car(
        id: map['id'] as int?,
        name: map['name'] as String,
        plate: map['plate'] as String,
        currentOdo: map['currentOdo'] as int,
        carModelKey: (map['carModelKey'] as String?) ?? 'mazda2_diesel_2017',
        photoPath: map['photoPath'] as String?,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );
}
