import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/packs/pack_registry.dart';
import '../../data/repositories/pack_repository.dart';
import 'add_car_screen.dart';
import 'feedback_screen.dart';
import 'pro_screen.dart';

class PackDetailScreen extends StatelessWidget {
  final CarPack pack;
  const PackDetailScreen({super.key, required this.pack});

  String _prettyCategory(String c) {
    return switch (c) {
      'fluids' => 'เธเธญเธเน€เธซเธฅเธง',
      'filters' => 'เธเธฃเธญเธ',
      'diesel' => 'เธ”เธตเน€เธเธฅ/DPF/EGR',
      'tires' => 'เธขเธฒเธ/เธฅเนเธญ',
      'safety' => 'เธเธงเธฒเธกเธเธฅเธญเธ”เธ เธฑเธข/เธเนเธงเธเธฅเนเธฒเธ',
      'electrical' => 'เนเธเธเนเธฒ',
      _ => c,
    };
  }

  String _prettyInterval(int? km, int? days) {
    final parts = <String>[];
    if (km != null) parts.add('เธ—เธธเธ ${km.toString()} km');
    if (days != null) {
      // เนเธเธฅเธเธเธฃเนเธฒเธงเน เนเธซเนเธเธเธญเนเธฒเธเธเนเธฒเธข
      final months = (days / 30).round();
      parts.add('เธ—เธธเธ ~$months เน€เธ”เธทเธญเธ');
    }
    return parts.isEmpty ? '-' : parts.join(' เธซเธฃเธทเธญ ');
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<PackRepository>();

    return Scaffold(
      appBar: AppBar(title: Text(pack.name)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: pack.isPro
            ? () => _showProLockedDialog(context)
            : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddCarScreen(initialPackKey: pack.key),
                  ),
                );
              },
        icon: Icon(pack.isPro ? Icons.lock : Icons.add),
        label: Text(pack.isPro ? 'Pro pack' : 'ใช้ pack นี้'),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: repo.getTemplatesPreview(pack.key),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final rows = snapshot.data!;
          if (rows.isEmpty) {
            return const Center(child: Text('เธขเธฑเธเนเธกเนเธกเธตเธฃเธฒเธขเธเธฒเธฃเนเธ pack เธเธตเน'));
          }

          // group by category
          final grouped = <String, List<Map<String, Object?>>>{};
          for (final r in rows) {
            final c = (r['category'] as String?) ?? 'other';
            grouped.putIfAbsent(c, () => []).add(r);
          }

          final categories = grouped.keys.toList()..sort();

          return ListView.builder(
            itemCount: categories.length,
            itemBuilder: (_, idx) {
              final cat = categories[idx];
              final items = grouped[cat]!;

              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_prettyCategory(cat)} (${items.length})',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        ...items.map((r) {
                          final title = r['title'] as String;
                          final km = r['intervalKm'] as int?;
                          final days = r['intervalDays'] as int?;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('โ€ข  '),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(title),
                                      const SizedBox(height: 2),
                                      Text(
                                        _prettyInterval(km, days),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

void _showProLockedDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('🔒 Pro pack'),
      content: const Text(
        'แพ็กนี้เป็นฟีเจอร์ Pro\n\n'
        'ตอนนี้ยังใช้งานไม่ได้ในเวอร์ชันฟรี แต่คุณสามารถดูรายการเช็คระยะในแพ็กนี้ได้ 🙂',
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FeedbackScreen()),
            );
          },
          child: const Text('ขอแพ็กเพิ่ม'),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProScreen()),
            );
          },
          child: const Text('ดูสิทธิ์ Pro'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('เข้าใจแล้ว'),
        ),
      ],
    ),
  );
}
