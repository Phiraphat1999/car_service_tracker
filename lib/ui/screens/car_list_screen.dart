import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:workmanager/workmanager.dart';
import '../../state/car_provider.dart';
import '../../cache/active_car_cache.dart';
import 'add_car_screen.dart';
import 'car_dashboard_screen.dart';
import 'edit_car_screen.dart';

class CarListScreen extends StatefulWidget {
  const CarListScreen({super.key});

  @override
  State<CarListScreen> createState() => _CarListScreenState();
}

class _CarListScreenState extends State<CarListScreen> {
  String? _activeCarId;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<CarProvider>().loadCars());
    _loadActiveCar();
  }

  Future<void> _loadActiveCar() async {
    final (_, carId, _) = await ActiveCarCache.get();
    if (!mounted) return;
    setState(() => _activeCarId = carId);
  }

  Future<void> _setPrimary(Car c) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await ActiveCarCache.set(
      uid: uid,
      carId: c.id!.toString(),
      carName: c.name,
    );

    await Workmanager().registerPeriodicTask(
      'parts_daily_check',
      'parts_daily_check',
      frequency: const Duration(hours: 24),
      constraints: Constraints(networkType: NetworkType.connected),
    );

    if (!mounted) return;
    setState(() => _activeCarId = c.id!.toString());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ตั้งเป็นรถหลักแล้ว ?')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<CarProvider>();
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('รถของฉัน'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'ออกจากระบบ',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddCarScreen()),
        ),
        child: const Icon(Icons.add),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text('กำลังใช้งาน: ${user?.email ?? '-'}'),
          ),
          Expanded(
            child: p.loading
                ? const Center(child: CircularProgressIndicator())
                : p.cars.isEmpty
                    ? const Center(child: Text('ยังไม่มีรถ กด + เพื่อเพิ่ม ??'))
                    : ListView.separated(
                        itemCount: p.cars.length,
                        separatorBuilder: (_, __) => const Divider(height: 0),
                        itemBuilder: (_, i) {
                          final c = p.cars[i];
                          final isPrimary = _activeCarId == c.id?.toString();
                          return ListTile(
                            leading: CircleAvatar(
                              radius: 22,
                              backgroundImage: (c.photoPath != null)
                                  ? FileImage(File(c.photoPath!))
                                  : null,
                              child: c.photoPath == null
                                  ? const Icon(Icons.directions_car)
                                  : null,
                            ),
                            title: Text(c.name),
                            subtitle: Text('ทะเบียน: ${c.plate} • ไมล์: ${c.currentOdo}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: isPrimary ? 'รถหลัก' : 'ตั้งเป็นรถหลัก',
                                  icon: Icon(
                                    isPrimary ? Icons.star : Icons.star_border,
                                    color: isPrimary ? Colors.amber : null,
                                  ),
                                  onPressed: isPrimary ? null : () => _setPrimary(c),
                                ),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onLongPress: () async {
                              final changed = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => EditCarScreen(car: c),
                                ),
                              );

                              if (changed == true && context.mounted) {
                                await context.read<CarProvider>().loadCars();
                              }
                            },
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CarDashboardScreen(car: c),
                                ),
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
