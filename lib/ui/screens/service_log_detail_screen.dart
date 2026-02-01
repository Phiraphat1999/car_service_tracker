import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/repositories/service_repository.dart';

class ServiceLogDetailScreen extends StatelessWidget {
  final Map<String, Object?> log;
  const ServiceLogDetailScreen({super.key, required this.log});

  @override
  Widget build(BuildContext context) {
    final repo = context.read<ServiceRepository>();
    final title = log['templateTitle'] as String? ?? 'รายละเอียดการบำรุงรักษา';
    final date = (log['dateAtService'] as String).split('T').first;
    final odo = log['odoAtService'] as int;
    final cost = (log['cost'] as num).toDouble();
    final note = log['note'] as String?;
    final shopName = log['shopName'] as String?;
    final logId = log['id'] as int?;
    final photosFuture =
        logId == null ? Future.value(<String>[]) : repo.getPhotoPathsByLogId(logId);

    return Scaffold(
      appBar: AppBar(title: const Text('รายละเอียดการบำรุงรักษา')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          _infoRow('วันที่', date),
          _infoRow('เลขไมล์', '$odo km'),
          _infoRow('ค่าใช้จ่าย', cost == 0 ? '-' : '${cost.toStringAsFixed(0)} ฿'),
          _infoRow('ร้าน', (shopName == null || shopName.isEmpty) ? '-' : shopName),
          if (note != null && note.isNotEmpty) _infoRow('โน้ต', note),
          const SizedBox(height: 16),
          Text('รูปประกอบ', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          FutureBuilder<List<String>>(
            future: photosFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final photos = snapshot.data ?? [];
              if (photos.isEmpty) {
                return const Text('ไม่มีรูปแนบ');
              }
              return SizedBox(
                height: 86,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: photos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final p = photos[i];
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(p),
                        width: 86,
                        height: 86,
                        fit: BoxFit.cover,
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 90, child: Text(label)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
