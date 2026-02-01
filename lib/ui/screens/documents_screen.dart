import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/car.dart';
import '../../data/models/car_document.dart';
import '../../data/repositories/document_repository.dart';
import '../../notifications/notification_service.dart';
import 'edit_document_screen.dart';

class DocumentsScreen extends StatefulWidget {
  final Car car;
  const DocumentsScreen({super.key, required this.car});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  late Future<List<CarDocument>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _future = context.read<DocumentRepository>().getByCar(widget.car.id!);
    setState(() {});
  }

  String _label(String type) => switch (type) {
        'tax' => 'ภาษี',
        'prb' => 'พ.ร.บ.',
        'insurance' => 'ประกัน',
        _ => type,
      };

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  int _daysLeft(DateTime expiry) => expiry.difference(DateTime.now()).inDays;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('เอกสารรถ • ${widget.car.name}'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final changed = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => EditDocumentScreen(car: widget.car),
            ),
          );
          if (changed == true) _reload();
        },
        icon: const Icon(Icons.add),
        label: const Text('เพิ่มเอกสาร'),
      ),
      body: FutureBuilder<List<CarDocument>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!;
          if (docs.isEmpty) {
            return const Center(child: Text('ยังไม่มีข้อมูลเอกสาร 🧾'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final d = docs[i];
              final left = _daysLeft(d.expiryDate);

              final statusText =
                  left >= 0 ? 'เหลือ $left วัน' : 'หมดอายุแล้ว ${left.abs()} วัน';

              return Card(
                child: ListTile(
                  title: Text(_label(d.type)),
                  subtitle: Text('หมดอายุ: ${_fmt(d.expiryDate)} • $statusText'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'edit') {
                        final changed = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditDocumentScreen(car: widget.car, doc: d),
                          ),
                        );
                        if (changed == true) _reload();
                      } else if (v == 'delete') {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('ลบเอกสารนี้?'),
                            content: const Text('การลบจะยกเลิกแจ้งเตือนของรายการนี้ด้วย'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('ยกเลิก'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('ลบ'),
                              ),
                            ],
                          ),
                        );
                        if (ok != true) return;

                        if (d.id != null) {
                          await NotificationService.cancelDocReminders(d.id!);
                        }

                        await context.read<DocumentRepository>().delete(d.id!);
                        _reload();
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('แก้ไข')),
                      PopupMenuItem(value: 'delete', child: Text('ลบ')),
                    ],
                  ),
                  onTap: () async {
                    final changed = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditDocumentScreen(car: widget.car, doc: d),
                      ),
                    );
                    if (changed == true) _reload();
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
