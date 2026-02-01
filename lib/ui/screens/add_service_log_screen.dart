import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../data/models/car.dart';
import '../../data/models/service_log.dart';
import '../../data/repositories/service_repository.dart';
import '../../state/car_provider.dart';
import '../../utils/image_storage.dart';

class AddServiceLogScreen extends StatefulWidget {
  final Car car;
  final int templateId;
  final String templateTitle;

  const AddServiceLogScreen({
    super.key,
    required this.car,
    required this.templateId,
    required this.templateTitle,
  });

  @override
  State<AddServiceLogScreen> createState() => _AddServiceLogScreenState();
}

class _AddServiceLogScreenState extends State<AddServiceLogScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _odo;
  final _shopCtrl = TextEditingController();
  final _cost = TextEditingController(text: '0');
  final _note = TextEditingController();
  final List<File> _pickedPhotos = [];
  final List<String> _savedPhotoPaths = [];
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    _odo = TextEditingController(text: widget.car.currentOdo.toString());
  }

  @override
  void dispose() {
    _odo.dispose();
    _shopCtrl.dispose();
    _cost.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    final picker = ImagePicker();
    final xs = await picker.pickMultiImage(imageQuality: 80);
    if (xs.isEmpty) return;

    for (final x in xs) {
      final savedPath = await ImageStorage.saveToAppDir(File(x.path), prefix: 'log');
      _savedPhotoPaths.add(savedPath);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<ServiceRepository>();

    return Scaffold(
      appBar: AppBar(title: Text('??????: ${widget.templateTitle}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _odo,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '????????????'),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null || n < 0) return '?????????????????????';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('????????'),
                subtitle: Text(
                  '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
                ),
                trailing: const Icon(Icons.calendar_month),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                    initialDate: _date,
                  );
                  if (picked != null) setState(() => _date = picked);
                },
              ),
              TextFormField(
                controller: _cost,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '?????????? (???)'),
                validator: (v) {
                  final n = double.tryParse(v ?? '');
                  if (n == null || n < 0) return '????????????????????????';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(labelText: '???? (?????????)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _shopCtrl,
                decoration: const InputDecoration(
                  labelText: '????/???/??????????? (?????????)',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickPhotos,
                      icon: const Icon(Icons.photo_library),
                      label: const Text('??????'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${_savedPhotoPaths.length} ???'),
                ],
              ),
              const SizedBox(height: 10),
              if (_savedPhotoPaths.isNotEmpty)
                SizedBox(
                  height: 86,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _savedPhotoPaths.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final p = _savedPhotoPaths[i];
                      return Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              File(p),
                              width: 86,
                              height: 86,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _savedPhotoPaths.removeAt(i);
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Icon(Icons.close, size: 16, color: Colors.white),
                              ),
                            ),
                          )
                        ],
                      );
                    },
                  ),
                ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;

                    final odo = int.parse(_odo.text);
                    final cost = double.parse(_cost.text);

                    // Fetch latest currentOdo from provider to avoid stale data.
                    final cars = context.read<CarProvider>().cars;
                    final currentCar = cars.firstWhere(
                      (c) => c.id == widget.car.id,
                      orElse: () => widget.car,
                    );

                    if (odo < currentCar.currentOdo) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '???????????? ($odo) ??????????????????????????? (${currentCar.currentOdo})',
                          ),
                        ),
                      );
                      return;
                    }

                    final log = ServiceLog(
                      carId: widget.car.id!,
                      templateId: widget.templateId,
                      odoAtService: odo,
                      dateAtService: _date,
                      cost: cost,
                      shopName: _shopCtrl.text.trim().isEmpty ? null : _shopCtrl.text.trim(),
                      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
                    );

                    final logId = await repo.insertLog(log);
                    await repo.insertLogPhotos(logId, _savedPhotoPaths);

                    // Optionally update currentOdo if log odo is higher.
                    if (odo > currentCar.currentOdo) {
                      await context
                          .read<CarProvider>()
                          .updateOdo(carId: currentCar.id!, newOdo: odo);
                    }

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
