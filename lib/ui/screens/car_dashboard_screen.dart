import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';
import '../../data/models/car.dart';
import '../../state/car_provider.dart';
import '../../state/service_provider.dart';
import '../../cache/active_car_cache.dart';
import 'add_service_log_screen.dart';
import 'calendar_screen.dart';
import 'documents_screen.dart';
import 'history_screen.dart';
import 'summary_screen.dart';
import '../widgets/calendar_preview.dart';
import '../parts/parts_list_screen.dart';


class CarDashboardScreen extends StatefulWidget {
  final Car car;
  const CarDashboardScreen({super.key, required this.car});

  @override
  State<CarDashboardScreen> createState() => _CarDashboardScreenState();
}

class _CarDashboardScreenState extends State<CarDashboardScreen> {
  late Car _car;

  @override
  void initState() {
    super.initState();
    _car = widget.car;
    Future.microtask(() {
      if (!mounted) return;
      context.read<ServiceProvider>().loadDashboard(
            carId: _car.id!,
            currentOdo: _car.currentOdo,
            carModelKey: _car.carModelKey,
            carName: _car.name,
          );

      Workmanager().registerPeriodicTask(
        'parts_daily_check',
        'parts_daily_check',
        frequency: const Duration(hours: 24),
        constraints: Constraints(networkType: NetworkType.connected),
      );
    });
  }

  Future<bool> _isPrimaryCar() async {
    final (_, carId, _) = await ActiveCarCache.get();
    return carId == _car.id?.toString();
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<ServiceProvider>();

    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<bool>(
          future: _isPrimaryCar(),
          builder: (_, snap) {
            final isPrimary = snap.data == true;
            return Row(
              children: [
                Text(_car.name),
                if (isPrimary) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.star, size: 18),
                ],
              ],
            );
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.description),
            tooltip: 'ภาษี / พ.ร.บ. / ประกัน',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DocumentsScreen(car: _car),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month),
            tooltip: 'ปฏิทิน',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CalendarScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'อัปเดตเลขไมล์',
            onPressed: () async {
              final newOdo = await _showUpdateOdoDialog(context, _car.currentOdo);
              if (newOdo == null) return;

              await context.read<CarProvider>().updateOdo(
                    carId: _car.id!,
                    newOdo: newOdo,
                  );
              await context.read<CarProvider>().loadCars();

              // ดึงรถล่าสุดจาก provider แล้วอัปเดต state
              final cars = context.read<CarProvider>().cars;
              final updated = cars.firstWhere((c) => c.id == _car.id);

              if (!mounted) return;
              setState(() => _car = updated);

              await context.read<ServiceProvider>().loadDashboard(
                    carId: _car.id!,
                    currentOdo: _car.currentOdo,
                    carModelKey: _car.carModelKey,
                    carName: _car.name,
                  );
            },
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'ประวัติ',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HistoryScreen(
                    carId: _car.id!,
                    carName: _car.name,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.pie_chart),
            tooltip: 'สรุป',
            onPressed: sp.loading
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SummaryScreen()),
                    );
                  },
          ),
        ],
      ),
      body: sp.loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              itemCount: sp.rows.length + 2,
              separatorBuilder: (_, i) => i <= 1
                  ? const SizedBox(height: 8)
                  : const Divider(height: 0),
              itemBuilder: (_, i) {
                if (i == 0) {
                  return const Padding(
                    padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: CalendarPreview(),
                  );
                }

                if (i == 1) {
                  return ListTile(
                    leading: const Icon(Icons.handyman),
                    title: const Text('อะไหล่'),
                    subtitle: const Text('ดูอายุอะไหล่ + เตือนระยะเปลี่ยน'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PartsListScreen(
                            carId: _car.id!.toString(),
                            currentOdo: _car.currentOdo,
                            carName: _car.name,
                          ),
                        ),
                      );
                    },
                  );
                }

                final r = sp.rows[i - 2];

                final badge = switch (r.status) {
                  DueStatus.ok => ('OK', Icons.check_circle),
                  DueStatus.soon => ('SOON', Icons.error_outline),
                  DueStatus.overdue => ('OVERDUE', Icons.warning_amber),
                };

                String sub = '';
                if (r.dueOdo != null) sub += 'ถึงที่ ~${r.dueOdo} km';
                if (r.dueDate != null) {
                  final d = r.dueDate!;
                  sub += (sub.isEmpty ? '' : ' • ') + 'ถึงที่ ${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
                }

                return ListTile(
                  title: Text(r.template.title),
                  subtitle: Text(sub.isEmpty ? 'ไม่มีรอบเตือน' : sub),
                  leading: Icon(badge.$2),
                  trailing: const Icon(Icons.add),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AddServiceLogScreen(
                          car: _car,
                          templateId: r.template.id,
                          templateTitle: r.template.title,
                        ),
                      ),
                    );
                    if (!context.mounted) return;
                    await context.read<ServiceProvider>().loadDashboard(
                          carId: _car.id!,
                          currentOdo: _car.currentOdo,
                          carModelKey: _car.carModelKey,
                          carName: _car.name,
                        );
                  },
                );
              },
            ),
    );
  }
}

Future<int?> _showUpdateOdoDialog(BuildContext context, int currentOdo) async {
  final controller = TextEditingController(text: currentOdo.toString());
  return showDialog<int>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('อัปเดตเลขไมล์ปัจจุบัน'),
      content: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'เลขไมล์ (km)',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(
          onPressed: () {
            final n = int.tryParse(controller.text.trim());
            if (n == null || n < 0) return;

            if (n < currentOdo) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('เลขไมล์ใหม่ห้ามน้อยกว่าเลขไมล์เดิม')),
              );
              return;
            }

            Navigator.pop(context, n);
          },
          child: const Text('บันทึก'),
        ),
      ],
    ),
  );
}
