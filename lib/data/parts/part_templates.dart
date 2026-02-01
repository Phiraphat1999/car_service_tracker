class PartTemplate {
  final String name;
  final String category;
  final int? intervalKm;
  final int? intervalKmMax;
  final int? intervalMonths;
  final int? intervalMonthsMax;
  final String? note;

  const PartTemplate({
    required this.name,
    required this.category,
    this.intervalKm,
    this.intervalKmMax,
    this.intervalMonths,
    this.intervalMonthsMax,
    this.note,
  });
}

const List<PartTemplate> mazda2PartTemplates = [
  PartTemplate(
    name: 'Oil filter',
    category: 'engine',
    intervalKm: 10000,
  ),
  PartTemplate(
    name: 'Air filter',
    category: 'engine',
    intervalKm: 20000,
  ),
  PartTemplate(
    name: 'Fuel filter',
    category: 'engine',
    intervalKm: 40000,
  ),
  PartTemplate(
    name: 'Brake pads',
    category: 'brake',
    intervalKm: 30000,
    intervalKmMax: 50000,
    note: 'Typical range 30,000–50,000 km',
  ),
  PartTemplate(
    name: 'Brake discs',
    category: 'brake',
    intervalKm: 60000,
  ),
  PartTemplate(
    name: 'Coolant',
    category: 'engine',
    intervalKm: 40000,
    intervalMonths: 24,
  ),
  PartTemplate(
    name: 'Battery',
    category: 'electrical',
    intervalMonths: 24,
    intervalMonthsMax: 36,
    note: 'Typical range 24–36 months',
  ),
];
