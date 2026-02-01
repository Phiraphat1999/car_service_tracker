import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/repositories/service_repository.dart';
import 'service_log_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  final int carId;
  final String carName;

  const HistoryScreen({
    super.key,
    required this.carId,
    required this.carName,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _category = 'all';
  late Future<List<Map<String, Object?>>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<ServiceRepository>().getHistory(widget.carId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('ประวัติ: ${widget.carName}'),
      ),
      body: Column(
        children: [
          // Filter bar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                const Text('หมวด: '),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _category,
                    decoration: const InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('ทั้งหมด')),
                      DropdownMenuItem(value: 'fluids', child: Text('ของเหลว')),
                      DropdownMenuItem(value: 'filters', child: Text('กรอง')),
                      DropdownMenuItem(value: 'diesel', child: Text('ดีเซล/DPF/EGR')),
                      DropdownMenuItem(value: 'tires', child: Text('ยาง/ล้อ')),
                      DropdownMenuItem(value: 'safety', child: Text('ความปลอดภัย/ช่วงล่าง')),
                      DropdownMenuItem(value: 'electrical', child: Text('ไฟฟ้า')),
                    ],
                    onChanged: (v) => setState(() => _category = v ?? 'all'),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // List
          Expanded(
            child: FutureBuilder<List<Map<String, Object?>>>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final data = snapshot.data!;
                final filtered = _category == 'all'
                    ? data
                    : data.where((e) => (e['category'] as String) == _category).toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('ยังไม่มีประวัติในหมวดนี้ 🧾'));
                }

                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 0),
                  itemBuilder: (_, i) {
                    final r = filtered[i];

                    final title = r['templateTitle'] as String;
                    final odo = r['odoAtService'] as int;
                    final date = (r['dateAtService'] as String).split('T').first;
                    final cost = (r['cost'] as num).toDouble();
                    final note = r['note'] as String?;
                    final shopName = r['shopName'] as String?;
                    final shopText = (shopName == null || shopName.isEmpty)
                        ? '?'
                        : '????: ${shopName}';


                    return ListTile(
                      title: Text(title),
                      subtitle: Text(
                        '?????? $date ? $odo km${note == null || note.isEmpty ? '' : ' ? $note'}
$shopText',
                      ),
                      trailing: Text(cost == 0 ? '-' : '${cost.toStringAsFixed(0)} ?'),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ServiceLogDetailScreen(log: r),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
