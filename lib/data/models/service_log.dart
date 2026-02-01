class ServiceLog {
  final int? id;
  final int carId;
  final int templateId;
  final int odoAtService;
  final DateTime dateAtService;
  final double cost;
  final String? title;
  final String? category;
  final String? status;
  final String? shopName;
  final String? note;

  ServiceLog({
    this.id,
    required this.carId,
    required this.templateId,
    required this.odoAtService,
    required this.dateAtService,
    required this.cost,
    this.title,
    this.category,
    this.status,
    this.shopName,
    this.note,
  });

  int get odo => odoAtService;
  DateTime get date => dateAtService;

  Map<String, Object?> toMap() => {
        'id': id,
        'carId': carId,
        'templateId': templateId,
        'odoAtService': odoAtService,
        'dateAtService': dateAtService.toIso8601String(),
        'cost': cost,
        'shopName': shopName,
        'note': note,
      };

  static ServiceLog fromMap(Map<String, Object?> map) => ServiceLog(
        id: map['id'] as int?,
        carId: map['carId'] as int,
        templateId: map['templateId'] as int,
        odoAtService: map['odoAtService'] as int,
        dateAtService: DateTime.parse(map['dateAtService'] as String),
        cost: (map['cost'] as num).toDouble(),
        title: map['templateTitle'] as String? ?? map['title'] as String?,
        category: map['category'] as String?,
        status: map['status'] as String?,
        shopName: map['shopName'] as String?,
        note: map['note'] as String?,
      );
}
