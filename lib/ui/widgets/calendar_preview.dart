import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/service_provider.dart';

class CalendarPreview extends StatelessWidget {
  const CalendarPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<ServiceProvider>();
    final now = DateTime.now();

    final days = List.generate(7, (i) {
      final d = now.add(Duration(days: i));
      final key = DateTime(d.year, d.month, d.day);
      return MapEntry(d, sp.calendarEvents[key] ?? []);
    });

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('7 วันถัดไป', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...days.map((e) => ListTile(
                  dense: true,
                  leading: Text('${e.key.day}/${e.key.month}'),
                  title: Text(e.value.isEmpty ? 'ไม่มีงาน' : '${e.value.length} งาน'),
                )),
          ],
        ),
      ),
    );
  }
}
