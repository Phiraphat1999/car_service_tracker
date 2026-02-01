import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../data/repositories/feedback_repository.dart';

class BacklogScreen extends StatelessWidget {
  const BacklogScreen({super.key});

  String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<FeedbackRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Backlog'),
        actions: [
          TextButton(
            onPressed: () async {
              final rows = await repo.getRequests(type: 'pack_request');
              if (!context.mounted) return;

              if (rows.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ยังไม่มีรายการให้คัดลอก')),
                );
                return;
              }

              final text = rows
                  .map((r) {
                    final msg = (r['message'] as String?) ?? '';
                    final createdAt = (r['createdAt'] as String?) ?? '';
                    final date = _formatDate(createdAt);
                    return '$date - $msg';
                  })
                  .join('\n');

              await Clipboard.setData(ClipboardData(text: text));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('คัดลอกแล้ว')),
              );
            },
            child: const Text('คัดลอก'),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: repo.getRequests(type: 'pack_request'),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final rows = snapshot.data!;
          if (rows.isEmpty) {
            return const Center(child: Text('ยังไม่มีคำขอ'));
          }

          return ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, __) => const Divider(height: 0),
            itemBuilder: (_, i) {
              final r = rows[i];
              final msg = (r['message'] as String?) ?? '';
              final createdAt = (r['createdAt'] as String?) ?? '';
              return ListTile(
                title: Text(msg),
                subtitle: Text(_formatDate(createdAt)),
                leading: const Icon(Icons.chat_bubble_outline),
                trailing: IconButton(
                  icon: const Icon(Icons.copy),
                  tooltip: 'คัดลอก',
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: msg),
                    );

                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('คัดลอกข้อความแล้ว 📋')),
                    );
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



