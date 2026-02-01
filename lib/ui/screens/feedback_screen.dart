import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/repositories/feedback_repository.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _msg = TextEditingController();

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<FeedbackRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('ขอแพ็กเพิ่ม')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Text(
                'อยากได้รุ่นไหน/ฟีเจอร์อะไรเพิ่ม?\nพิมพ์ไว้ได้เลย เดี๋ยวเก็บเป็น backlog 😄',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _msg,
                maxLines: 6,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'ข้อความ',
                  hintText: 'เช่น: Toyota Vios 2018 / D-Max 1.9 / Honda Click 160…',
                ),
                validator: (v) =>
                    (v == null || v.trim().length < 5) ? 'พิมพ์รายละเอียดอีกนิด' : null,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;

                    await repo.insertRequest(
                      type: 'pack_request',
                      message: _msg.text.trim(),
                    );

                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('รับเรื่องแล้ว ✅ ขอบคุณ!')),
                    );
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.send),
                  label: const Text('ส่งคำขอ'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
