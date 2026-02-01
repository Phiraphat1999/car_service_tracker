import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/car.dart';
import '../../data/models/car_document.dart';
import '../../data/repositories/document_repository.dart';
import '../../notifications/notification_service.dart';

class EditDocumentScreen extends StatefulWidget {
  final Car car;
  final CarDocument? doc;
  const EditDocumentScreen({super.key, required this.car, this.doc});

  @override
  State<EditDocumentScreen> createState() => _EditDocumentScreenState();
}

class _EditDocumentScreenState extends State<EditDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _noteCtrl = TextEditingController();

  late String _type; // tax / prb / insurance
  DateTime? _expiry;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _type = widget.doc?.type ?? 'tax';
    _expiry = widget.doc?.expiryDate;
    _noteCtrl.text = widget.doc?.note ?? '';
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  String _label(String type) => switch (type) {
        'tax' => 'ภาษี',
        'prb' => 'พ.ร.บ.',
        'insurance' => 'ประกัน',
        _ => type,
      };

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null) return;
    setState(() => _expiry = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_expiry == null) return;

    setState(() => _saving = true);
    try {
      final repo = context.read<DocumentRepository>();

      final isEdit = widget.doc != null;
      final doc = CarDocument(
        id: widget.doc?.id,
        carId: widget.car.id!,
        type: _type,
        expiryDate: _expiry!,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        createdAt: widget.doc?.createdAt ?? DateTime.now(),
      );

      int docId;
      if (isEdit) {
        await repo.update(doc);
        docId = doc.id!;
      } else {
        docId = await repo.insert(doc);
      }

      await NotificationService.scheduleDocReminders(
        docId: docId,
        title: 'เตือนเอกสารรถ • ${widget.car.name}',
        expiryDate: doc.expiryDate,
        daysBefore: 30,
        daysAfter: 90,
        typeLabel: _label(doc.type),
        hour: 9,
        minute: 0,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.doc != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'แก้ไขเอกสาร' : 'เพิ่มเอกสาร')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(labelText: 'ประเภทเอกสาร'),
                items: const [
                  DropdownMenuItem(value: 'tax', child: Text('ภาษี')),
                  DropdownMenuItem(value: 'prb', child: Text('พ.ร.บ.')),
                  DropdownMenuItem(value: 'insurance', child: Text('ประกัน')),
                ],
                onChanged: (v) => setState(() => _type = v ?? 'tax'),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('วันหมดอายุ'),
                subtitle: Text(_expiry == null ? 'ยังไม่ได้เลือก' : _fmt(_expiry!)),
                trailing: OutlinedButton(
                  onPressed: _pickExpiry,
                  child: const Text('เลือกวันที่'),
                ),
              ),
              if (_expiry == null)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'กรุณาเลือกวันหมดอายุ',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ),
              TextFormField(
                controller: _noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'หมายเหตุ (ไม่บังคับ)',
                  hintText: 'เช่น ต่อที่ ตรอ./เอเจนซี่/บริษัทประกัน',
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'กำลังบันทึก...' : 'บันทึกและตั้งแจ้งเตือน'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
