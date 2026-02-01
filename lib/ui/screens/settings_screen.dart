import 'package:flutter/material.dart';
import '../cache/app_settings_cache.dart';
import '../notifications/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifyPrimaryOnly = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final v = await AppSettingsCache.getNotifyPrimaryOnly();
    setState(() {
      _notifyPrimaryOnly = v;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('ตั้งค่า')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('เตือนเฉพาะรถหลัก'),
            subtitle: const Text('แจ้งเตือนบำรุงรักษา/อะไหล่เฉพาะรถที่ตั้งเป็นรถหลัก'),
            value: _notifyPrimaryOnly,
            onChanged: (v) async {
              setState(() => _notifyPrimaryOnly = v);
              await AppSettingsCache.setNotifyPrimaryOnly(v);
            },
          ),
          ListTile(
            leading: const Icon(Icons.notifications_off),
            title: const Text('ล้างการแจ้งเตือนทั้งหมด'),
            subtitle: const Text('ใช้กรณีต้องการตั้งค่าใหม่'),
            onTap: () async {
              await NotificationService.instance.cancelAll();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('ล้างเรียบร้อย ?')),
              );
            },
          ),
        ],
      ),
    );
  }
}
