import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/car_part.dart';
import '../../state/service_provider.dart';

class PartFormScreen extends StatefulWidget {
  final String carId;
  final int currentOdo;
  final CarPart? editing;

  const PartFormScreen({
    super.key,
    required this.carId,
    required this.currentOdo,
    this.editing,
  });

  @override
  State<PartFormScreen> createState() => _PartFormScreenState();
}

class _PartFormScreenState extends State<PartFormScreen> {
  final _form = GlobalKey<FormState>();

  late String name;
  late String category;
  String? brand;
  String? serial;
  String? purchasedFrom;

  double partCost = 0;
  double laborCost = 0;

  DateTime installedAt = DateTime.now();
  int installedOdo = 0;

  int? intervalKm;
  int? intervalMonths;
  String? note;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    name = e?.name ?? '';
    category = e?.category ?? 'other';
    brand = e?.brand;
    serial = e?.serialNumber;
    purchasedFrom = e?.purchasedFrom;
    partCost = e?.partCost ?? 0;
    laborCost = e?.laborCost ?? 0;
    installedAt = e?.installedAt ?? DateTime.now();
    installedOdo = e?.installedOdo ?? widget.currentOdo;
    intervalKm = e?.intervalKm;
    intervalMonths = e?.intervalMonths;
    note = e?.note;
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.editing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'แก้ไขอะไหล่' : 'เพิ่มอะไหล่'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            TextFormField(
              initialValue: name,
              decoration: const InputDecoration(
                labelText: 'ชื่ออะไหล่',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'กรอกชื่ออะไหล่' : null,
              onChanged: (v) => name = v,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: category,
              decoration: const InputDecoration(
                labelText: 'หมวด',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'engine', child: Text('เครื่องยนต์')),
                DropdownMenuItem(value: 'transmission', child: Text('เกียร์')),
                DropdownMenuItem(value: 'brake', child: Text('เบรก')),
                DropdownMenuItem(value: 'suspension', child: Text('ช่วงล่าง')),
                DropdownMenuItem(value: 'interior', child: Text('ภายใน')),
                DropdownMenuItem(value: 'body', child: Text('ตัวถัง')),
                DropdownMenuItem(value: 'other', child: Text('อื่นๆ')),
              ],
              onChanged: (v) => setState(() => category = v ?? 'other'),
            ),
            const SizedBox(height: 10),
            _row2(
              TextFormField(
                initialValue: brand ?? '',
                decoration: const InputDecoration(labelText: 'Brand', border: OutlineInputBorder()),
                onChanged: (v) => brand = v.trim().isEmpty ? null : v,
              ),
              TextFormField(
                initialValue: serial ?? '',
                decoration: const InputDecoration(labelText: 'Serial', border: OutlineInputBorder()),
                onChanged: (v) => serial = v.trim().isEmpty ? null : v,
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              initialValue: purchasedFrom ?? '',
              decoration: const InputDecoration(
                labelText: 'ร้าน/ศูนย์/ที่ซื้อ',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => purchasedFrom = v.trim().isEmpty ? null : v,
            ),
            const SizedBox(height: 10),
            _row2(
              TextFormField(
                initialValue: partCost.toStringAsFixed(2),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'ราคาอะไหล่', border: OutlineInputBorder()),
                onChanged: (v) => partCost = double.tryParse(v) ?? 0,
              ),
              TextFormField(
                initialValue: laborCost.toStringAsFixed(2),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'ค่าแรง', border: OutlineInputBorder()),
                onChanged: (v) => laborCost = double.tryParse(v) ?? 0,
              ),
            ),
            const SizedBox(height: 10),
            _row2(
              TextFormField(
                initialValue: installedOdo.toString(),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'ไมล์ตอนติดตั้ง', border: OutlineInputBorder()),
                onChanged: (v) => installedOdo = int.tryParse(v) ?? widget.currentOdo,
              ),
              _datePicker(context),
            ),
            const SizedBox(height: 10),
            _row2(
              TextFormField(
                initialValue: intervalKm?.toString() ?? '',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'ระยะเปลี่ยน (km)', border: OutlineInputBorder()),
                onChanged: (v) => intervalKm = v.trim().isEmpty ? null : int.tryParse(v),
              ),
              TextFormField(
                initialValue: intervalMonths?.toString() ?? '',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'ระยะเปลี่ยน (เดือน)', border: OutlineInputBorder()),
                onChanged: (v) => intervalMonths = v.trim().isEmpty ? null : int.tryParse(v),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              initialValue: note ?? '',
              decoration: const InputDecoration(
                labelText: 'หมายเหตุ',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              onChanged: (v) => note = v.trim().isEmpty ? null : v,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('บันทึก'),
              onPressed: _save,
            )
          ],
        ),
      ),
    );
  }

  Widget _datePicker(BuildContext context) {
    return OutlinedButton.icon(
      icon: const Icon(Icons.date_range),
      label: Text('${installedAt.day}/${installedAt.month}/${installedAt.year}'),
      onPressed: () async {
        final picked = await showDatePicker(
          context: context,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
          initialDate: installedAt,
        );
        if (picked != null) setState(() => installedAt = picked);
      },
    );
  }

  Widget _row2(Widget a, Widget b) {
    return Row(
      children: [
        Expanded(child: a),
        const SizedBox(width: 10),
        Expanded(child: b),
      ],
    );
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;

    final now = DateTime.now();
    final sp = context.read<ServiceProvider>();

    final part = CarPart(
      id: widget.editing?.id ?? '',
      name: name.trim(),
      category: category,
      brand: (brand ?? '').trim().isEmpty ? null : brand!.trim(),
      serialNumber: (serial ?? '').trim().isEmpty ? null : serial!.trim(),
      purchasedFrom: (purchasedFrom ?? '').trim().isEmpty ? null : purchasedFrom!.trim(),
      partCost: partCost,
      laborCost: laborCost,
      installedAt: installedAt,
      installedOdo: installedOdo,
      intervalKm: intervalKm,
      intervalMonths: intervalMonths,
      note: note,
      photos: widget.editing?.photos ?? [],
      createdAt: widget.editing?.createdAt ?? now,
      updatedAt: now,
    );

    if (widget.editing == null) {
      await sp.addPart(widget.carId, part);
    } else {
      await sp.updatePart(widget.carId, part);
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }
}
