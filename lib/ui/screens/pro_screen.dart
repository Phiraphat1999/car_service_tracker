import 'package:flutter/material.dart';

class ProScreen extends StatelessWidget {
  const ProScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pro')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pro จะได้อะไรเพิ่ม', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('✅ Free', style: TextStyle(fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('• บันทึกเช็คระยะ + ประวัติ\n• Service packs ฟรี\n• เตือน OK/Soon/Overdue'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('🔒 Pro (เร็ว ๆ นี้)', style: TextStyle(fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text(
                      '• ใช้ Pro packs (รุ่นรถ/แพ็กพิเศษ)\n'
                      '• OBD2 (ดึงค่าจากรถ)\n'
                      '• Export รายงาน PDF/CSV\n'
                      '• Cloud Sync (หลายเครื่อง)',
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('โหมด Pro จะเปิดให้ใช้งานในอนาคต 🙂')),
                  );
                },
                icon: const Icon(Icons.lock),
                label: const Text('อัปเกรดเป็น Pro (เร็ว ๆ นี้)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
