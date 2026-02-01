import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../data/models/car.dart';
import '../../data/repositories/service_repository.dart';
import '../../state/car_provider.dart';
import '../../utils/image_storage.dart';

class EditCarScreen extends StatefulWidget {
  final Car car;
  const EditCarScreen({super.key, required this.car});

  @override
  State<EditCarScreen> createState() => _EditCarScreenState();
}

class _EditCarScreenState extends State<EditCarScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _plate;
  late final TextEditingController _odo;

  String? _photoPath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.car.name);
    _plate = TextEditingController(text: widget.car.plate);
    _odo = TextEditingController(text: widget.car.currentOdo.toString());
    _photoPath = widget.car.photoPath;
  }

  @override
  void dispose() {
    _name.dispose();
    _plate.dispose();
    _odo.dispose();
    super.dispose();
  }

  Future<void> _pickCarPhoto() async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (x == null) return;
    final saved = await ImageStorage.saveToAppDir(File(x.path), prefix: 'car');
    setState(() => _photoPath = saved);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final newOdo = int.tryParse(_odo.text.trim()) ?? -1;
    if (newOdo < 0) return;

    setState(() => _saving = true);
    try {
      final serviceRepo = context.read<ServiceRepository>();
      final maxLoggedOdo = await serviceRepo.getMaxLoggedOdo(widget.car.id!);

      if (newOdo < maxLoggedOdo) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ไมล์ใหม่ต้องไม่ต่ำกว่าไมล์ที่เคยบันทึกไว้ ($maxLoggedOdo km)'),
          ),
        );
        return;
      }

      final updated = Car(
        id: widget.car.id,
        name: _name.text.trim(),
        plate: _plate.text.trim(),
        currentOdo: newOdo,
        carModelKey: widget.car.carModelKey,
        photoPath: _photoPath,
        createdAt: widget.car.createdAt,
      );

      await context.read<CarProvider>().updateCar(updated);

      if (!mounted) return;
      Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = _photoPath;

    return Scaffold(
      appBar: AppBar(title: const Text('แก้ไขข้อมูลรถ')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              GestureDetector(
                onTap: _pickCarPhoto,
                child: Container(
                  height: 130,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: img != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.file(File(img), fit: BoxFit.cover),
                        )
                      : const Center(child: Text('แตะเพื่อเปลี่ยนรูป')),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'ชื่อรถ'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'กรอกชื่อรถ' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _plate,
                decoration: const InputDecoration(labelText: 'เลขทะเบียน'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'กรอกเลขทะเบียน' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _odo,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'เลขไมล์ปัจจุบัน (km)'),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null || n < 0) return 'กรอกเลขไมล์ให้ถูกต้อง';
                  return null;
                },
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'กำลังบันทึก...' : 'บันทึก'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
