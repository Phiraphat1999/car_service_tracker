enum DueStatus { ok, soon, overdue }

class ItemProgress {
  final String title;
  final String category;
  final DueStatus status;
  final double progress; // 0.0 - 1.0 (1.0 = ถึงกำหนด/เกิน)

  const ItemProgress({
    required this.title,
    required this.category,
    required this.status,
    required this.progress,
  });
}
