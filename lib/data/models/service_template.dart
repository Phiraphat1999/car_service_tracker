class ServiceTemplate {
  final int id;
  final String carModelKey;
  final String title;
  final String category;
  final int? intervalKm;
  final int? intervalDays;

  ServiceTemplate({
    required this.id,
    required this.carModelKey,
    required this.title,
    required this.category,
    required this.intervalKm,
    required this.intervalDays,
  });

  static ServiceTemplate fromMap(Map<String, Object?> map) => ServiceTemplate(
        id: map['id'] as int,
        carModelKey: map['carModelKey'] as String,
        title: map['title'] as String,
        category: map['category'] as String,
        intervalKm: map['intervalKm'] as int?,
        intervalDays: map['intervalDays'] as int?,
      );
}
