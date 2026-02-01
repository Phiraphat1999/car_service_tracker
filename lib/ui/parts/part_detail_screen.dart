import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../state/service_provider.dart';
import '../screens/calendar_screen.dart';
import 'part_form_screen.dart';

class PartDetailScreen extends StatelessWidget {
  final String carId;
  final String partId;
  final int currentOdo;
  final String carName;

  const PartDetailScreen({
    super.key,
    required this.carId,
    required this.partId,
    required this.currentOdo,
    required this.carName,
  });

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<ServiceProvider>();
    final part = sp.parts.firstWhere((p) => p.id == partId);
    final df = DateFormat('d/M/yyyy');

    final status = sp.partStatus(part, currentOdo);
    final progress = sp.partProgress(part, currentOdo);

    String statusText() => status == DueStatus.overdue
        ? 'เกินกำหนด'
        : status == DueStatus.soon
            ? 'ใกล้ถึง'
            : 'ปกติ';

    Color statusColor() => status == DueStatus.overdue
        ? Colors.redAccent
        : status == DueStatus.soon
            ? Colors.orange
            : Colors.green;

    return Scaffold(
      appBar: AppBar(
        title: Text(part.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final ok = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PartFormScreen(
                    carId: carId,
                    currentOdo: currentOdo,
                    editing: part,
                  ),
                ),
              );
              if (ok == true && context.mounted) {
                await context.read<ServiceProvider>().loadParts(
                      carId,
                      currentOdo: currentOdo,
                      carName: carName,
                    );
                Navigator.pop(context, true);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('ลบอะไหล่?'),
                  content: const Text('การลบจะเอาข้อมูลนี้ออกถาวร'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ยกเลิก')),
                    FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('ลบ')),
                  ],
                ),
              );

              if (confirm == true && context.mounted) {
                await context.read<ServiceProvider>().deletePart(carId, partId);
                Navigator.pop(context, true);
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: statusColor(),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          statusText(),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const Spacer(),
                      Text('${(progress * 100).clamp(0, 100).toStringAsFixed(0)}%'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress.isNaN ? 0 : progress.clamp(0, 1),
                      minHeight: 10,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    icon: const Icon(Icons.calendar_month),
                    label: const Text('ดูในปฏิทิน'),
                    onPressed: () {
                      final due = part.nextDueDate;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CalendarScreen(initialDay: due),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  _row('Brand', part.brand ?? '—'),
                  _row('Serial', part.serialNumber ?? '—'),
                  _row('Purchased from', part.purchasedFrom ?? '—'),
                  const Divider(),
                  _row('Installed date', df.format(part.installedAt)),
                  _row('Installed odo', '${part.installedOdo} km'),
                  _row('Interval', _intervalText(part.intervalKm, part.intervalMonths)),
                  _row('Next due (km)', part.nextDueOdo?.toString() ?? '—'),
                  _row('Next due (date)', part.nextDueDate == null ? '—' : df.format(part.nextDueDate!)),
                  const Divider(),
                  _row('Part cost', part.partCost.toStringAsFixed(2)),
                  _row('Labor cost', part.laborCost.toStringAsFixed(2)),
                  _row('Total', part.totalCost.toStringAsFixed(2), bold: true),
                  if ((part.note ?? '').trim().isNotEmpty) ...[
                    const Divider(),
                    Text('Note', style: TextStyle(color: Colors.grey[700])),
                    const SizedBox(height: 6),
                    Text(part.note!),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text('Photos', style: TextStyle(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      IconButton(
                        tooltip: 'เพิ่มรูป',
                        icon: const Icon(Icons.add_a_photo),
                        onPressed: () => _pickAndUpload(context, carId, part.id),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _PhotoGrid(
                    urls: part.photos,
                    onRemove: (url) async {
                      await context.read<ServiceProvider>().removePhotoFromPart(
                        carId: carId,
                        partId: part.id,
                        url: url,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(k, style: TextStyle(color: Colors.grey[700]))),
          Text(v, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
        ],
      ),
    );
  }

  String _intervalText(int? km, int? months) {
    final a = km == null ? null : '$km km';
    final b = months == null ? null : '$months เดือน';
    if (a == null && b == null) return '—';
    if (a != null && b != null) return '$a หรือ $b';
    return a ?? b!;
  }
}

Future<void> _pickAndUpload(BuildContext context, String carId, String partId) async {
  final picker = ImagePicker();
  final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
  if (file == null) return;

  final sp = context.read<ServiceProvider>();
  final url = await sp.uploadPartPhoto(carId: carId, partId: partId, file: file);
  await sp.addPhotoToPart(carId: carId, partId: partId, url: url);

  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('อัปโหลดสำเร็จ')),
    );
  }
}

class _PhotoGrid extends StatelessWidget {
  final List<String> urls;
  final Future<void> Function(String url) onRemove;

  const _PhotoGrid({required this.urls, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) return const Text('ยังไม่มีรูปแนบ');

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: urls.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemBuilder: (_, i) {
        final url = urls[i];
        return Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  url,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned(
              right: 4,
              top: 4,
              child: InkWell(
                onTap: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('ลบรูป?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ยกเลิก')),
                        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('ลบ')),
                      ],
                    ),
                  );
                  if (ok == true) await onRemove(url);
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Icon(Icons.close, size: 16, color: Colors.white),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
