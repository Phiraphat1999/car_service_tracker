import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/service_provider.dart';
import '../../domain/maintenance_status.dart';

class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  String _catName(String c) => switch (c) {
        'fluids' => 'ของเหลว',
        'filters' => 'กรอง',
        'diesel' => 'ดีเซล/DPF/EGR',
        'tires' => 'ยาง/ล้อ',
        'safety' => 'ช่วงล่าง/เบรก',
        'electrical' => 'ไฟฟ้า',
        _ => c,
      };

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<ServiceProvider>();
    final items = sp.currentCarProgress; // ⬅️ เราจะเพิ่มใน provider ข้อถัดไป

    final ok = items.where((e) => e.status == DueStatus.ok).length;
    final soon = items.where((e) => e.status == DueStatus.soon).length;
    final overdue = items.where((e) => e.status == DueStatus.overdue).length;

    final total = (ok + soon + overdue).clamp(1, 999999);
    final okPct = ok / total;
    final soonPct = soon / total;
    final overduePct = overdue / total;

    // group by category
    final byCat = <String, List<ItemProgress>>{};
    for (final it in items) {
      byCat.putIfAbsent(it.category, () => []).add(it);
    }
    final sorted = items.toList()..sort((a, b) => b.progress.compareTo(a.progress));
    final top3 = sorted.take(3).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('สรุปการบำรุงรักษา')),
      body: items.isEmpty
          ? const Center(child: Text('ยังไม่มีข้อมูลรายการบำรุงรักษา'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('ภาพรวม', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),

                // Donut Chart
                SizedBox(
                  height: 220,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 65,
                      sections: [
                        PieChartSectionData(
                          value: okPct * 100,
                          title: 'OK',
                          radius: 55,
                        ),
                        PieChartSectionData(
                          value: soonPct * 100,
                          title: 'SOON',
                          radius: 55,
                        ),
                        PieChartSectionData(
                          value: overduePct * 100,
                          title: 'OVER',
                          radius: 55,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),
                Text('OK: $ok • ใกล้ถึง: $soon • เกินกำหนด: $overdue'),

                const SizedBox(height: 18),
                Text('แยกตามหมวด', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),

                ...byCat.entries.map((e) {
                  final cat = e.key;
                  final list = e.value;

                  // เอาค่า progress เฉลี่ยของหมวด
                  final avg =
                      list.map((x) => x.progress).fold<double>(0, (a, b) => a + b) / list.length;

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${_catName(cat)} (${list.length})'),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(value: avg),
                          const SizedBox(height: 6),
                          Text('ความใกล้ถึงโดยเฉลี่ย ${(avg * 100).round()}%'),
                        ],
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 18),
                Text('ใกล้ถึงที่สุด', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),

                ...top3.map((it) => ListTile(
                      title: Text(it.title),
                      subtitle: Text(
                        '${_catName(it.category)} • ${(it.progress * 100).round()}%',
                      ),
                      trailing: Text(it.status.name.toUpperCase()),
                    )),
              ],
            ),
    );
  }
}
