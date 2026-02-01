import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/car_part.dart';
import '../../state/service_provider.dart';
import 'part_detail_screen.dart';
import 'part_form_screen.dart';

class PartsListScreen extends StatefulWidget {
  final String carId;
  final int currentOdo;
  final String carName;

  const PartsListScreen({
    super.key,
    required this.carId,
    required this.currentOdo,
    required this.carName,
  });

  @override
  State<PartsListScreen> createState() => _PartsListScreenState();
}

class _PartsListScreenState extends State<PartsListScreen> {
  String _query = '';
  String _cat = 'all';
  bool _onlyDue = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ServiceProvider>().loadParts(
            widget.carId,
            currentOdo: widget.currentOdo,
            carName: widget.carName,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<ServiceProvider>();
    final parts = sp.parts;

    final filtered = parts.where((p) {
      final qOk = _query.trim().isEmpty
          ? true
          : (p.name.toLowerCase().contains(_query.toLowerCase()) ||
              (p.brand ?? '').toLowerCase().contains(_query.toLowerCase()));

      final catOk = _cat == 'all' ? true : p.category == _cat;

      final dueOk = !_onlyDue
          ? true
          : sp.partStatus(p, widget.currentOdo) != DueStatus.ok;

      return qOk && catOk && dueOk;
    }).toList();

    // แยกเรียง: overdue > soon > ok
    filtered.sort((a, b) {
      int rank(CarPart p) {
        final s = sp.partStatus(p, widget.currentOdo);
        return s == DueStatus.overdue ? 0 : s == DueStatus.soon ? 1 : 2;
      }

      final ra = rank(a);
      final rb = rank(b);
      if (ra != rb) return ra.compareTo(rb);
      return b.installedAt.compareTo(a.installedAt);
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('อะไหล่'),
        actions: [
          IconButton(
            tooltip: 'เพิ่มอะไหล่',
            icon: const Icon(Icons.add),
            onPressed: () async {
              final res = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PartFormScreen(
                    carId: widget.carId,
                    currentOdo: widget.currentOdo,
                  ),
                ),
              );
              if (res == true && context.mounted) {
                context.read<ServiceProvider>().loadParts(
                      widget.carId,
                      currentOdo: widget.currentOdo,
                      carName: widget.carName,
                    );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _filters(),
          Expanded(
            child: sp.partsLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? const Center(child: Text('ยังไม่มีข้อมูลอะไหล่'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => _PartCard(
                          part: filtered[i],
                          currentOdo: widget.currentOdo,
                          onTap: () async {
                            final ok = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PartDetailScreen(
                                  carId: widget.carId,
                                  partId: filtered[i].id,
                                  currentOdo: widget.currentOdo,
                                  carName: widget.carName,
                                ),
                              ),
                            );
                            if (ok == true && context.mounted) {
                              context.read<ServiceProvider>().loadParts(
                                    widget.carId,
                                    currentOdo: widget.currentOdo,
                                    carName: widget.carName,
                                  );
                            }
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _filters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: Column(
        children: [
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'ค้นหาอะไหล่/แบรนด์',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _cat,
                  decoration: const InputDecoration(
                    labelText: 'หมวด',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('ทั้งหมด')),
                    DropdownMenuItem(value: 'engine', child: Text('เครื่องยนต์')),
                    DropdownMenuItem(value: 'transmission', child: Text('เกียร์')),
                    DropdownMenuItem(value: 'brake', child: Text('เบรก')),
                    DropdownMenuItem(value: 'suspension', child: Text('ช่วงล่าง')),
                    DropdownMenuItem(value: 'interior', child: Text('ภายใน')),
                    DropdownMenuItem(value: 'body', child: Text('ตัวถัง')),
                    DropdownMenuItem(value: 'other', child: Text('อื่นๆ')),
                  ],
                  onChanged: (v) => setState(() => _cat = v ?? 'all'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ใกล้ถึง/เกิน'),
                  value: _onlyDue,
                  onChanged: (v) => setState(() => _onlyDue = v),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PartCard extends StatelessWidget {
  final CarPart part;
  final int currentOdo;
  final VoidCallback onTap;

  const _PartCard({
    required this.part,
    required this.currentOdo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<ServiceProvider>();
    final status = sp.partStatus(part, currentOdo);
    final progress = sp.partProgress(part, currentOdo);
    final df = DateFormat('d/M/yyyy');

    Color badgeColor() {
      switch (status) {
        case DueStatus.overdue:
          return Colors.redAccent;
        case DueStatus.soon:
          return Colors.orange;
        case DueStatus.ok:
          return Colors.green;
      }
    }

    String badgeText() {
      switch (status) {
        case DueStatus.overdue:
          return 'เกินกำหนด';
        case DueStatus.soon:
          return 'ใกล้ถึง';
        case DueStatus.ok:
          return 'ปกติ';
      }
    }

    final nextOdo = part.nextDueOdo;
    final nextDate = part.nextDueDate;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    child: Icon(_catIcon(part.category)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          part.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${part.brand ?? '—'} • ติดตั้ง ${df.format(part.installedAt)} • ${part.installedOdo} km',
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: badgeColor(),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeText(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Next: ${nextOdo != null ? '$nextOdo km' : '—'}'
                      '${nextDate != null ? ' • ${df.format(nextDate)}' : ''}',
                    ),
                  ),
                  Text('${(progress * 100).clamp(0, 100).toStringAsFixed(0)}%'),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress.isNaN ? 0 : progress.clamp(0, 1),
                  minHeight: 8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _catIcon(String c) {
    switch (c) {
      case 'engine':
        return Icons.settings;
      case 'transmission':
        return Icons.sync_alt;
      case 'brake':
        return Icons.warning_amber_rounded;
      case 'suspension':
        return Icons.waves;
      case 'interior':
        return Icons.event_seat;
      case 'body':
        return Icons.directions_car;
      default:
        return Icons.build;
    }
  }
}
