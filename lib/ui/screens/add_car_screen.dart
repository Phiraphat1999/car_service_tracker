import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/packs/pack_registry.dart';
import '../../state/car_provider.dart';
import '../../utils/image_storage.dart';

class AddCarScreen extends StatefulWidget {
  final String? initialPackKey;
  const AddCarScreen({super.key, this.initialPackKey});

  @override
  State<AddCarScreen> createState() => _AddCarScreenState();
}

class _AddCarScreenState extends State<AddCarScreen> {
  CarPack _selectedPack = PackRegistry.defaultPack;
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _plate = TextEditingController();
  final _odo = TextEditingController(text: '0');
  File? _pickedImage;
  String? _savedPhotoPath;

  @override
  void initState() {
    super.initState();
    if (widget.initialPackKey != null) {
      _selectedPack = PackRegistry.byKey(widget.initialPackKey!);
    }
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
    final x = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (x == null) return;
    setState(() => _pickedImage = File(x.path));

    final savedPath = await ImageStorage.saveToAppDir(
      _pickedImage!,
      prefix: 'car',
    );
    setState(() => _savedPhotoPath = savedPath);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.read<CarProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('???????')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              GestureDetector(
                onTap: _pickCarPhoto,
                child: Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: _savedPhotoPath != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.file(
                            File(_savedPhotoPath!),
                            fit: BoxFit.cover,
                          ),
                        )
                      : const Center(child: Text('?????????????????????')),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<CarPack>(
                value: _selectedPack,
                decoration: const InputDecoration(labelText: '?????? (Service Pack)'),
                items: PackRegistry.packs
                    .map((pack) => DropdownMenuItem(value: pack, child: Text(pack.name)))
                    .toList(),
                onChanged: (value) =>
                    setState(() => _selectedPack = value ?? PackRegistry.defaultPack),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: '?????? (????/????????)'),
                validator: (v) => (v == null || v.trim().isEmpty) ? '??????????' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _plate,
                decoration: const InputDecoration(labelText: '???????'),
                validator: (v) => (v == null || v.trim().isEmpty) ? '???????????' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _odo,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '???????????????'),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null || n < 0) return '?????????????????????';
                  return null;
                },
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;

                    if (_pickedImage != null) {
                      try {
                        _savedPhotoPath = await ImageStorage.saveToAppDir(
                          _pickedImage!,
                          prefix: 'car',
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('??????????????????: $e')),
                        );
                        return;
                      }
                    }

                    await p.addCar(
                      name: _name.text.trim(),
                      plate: _plate.text.trim(),
                      currentOdo: int.parse(_odo.text),
                      carModelKey: _selectedPack.key,
                      photoPath: _savedPhotoPath,
                    );

                    if (!mounted) return;
                    Navigator.pop(context);
                  },
                  child: const Text('??????'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
