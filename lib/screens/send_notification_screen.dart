import 'package:flutter/material.dart';
import '../models.dart';
import '../services/supabase_service.dart';

class SendNotificationScreen extends StatefulWidget {
  final AppUser me;
  final AppUser partner;
  const SendNotificationScreen({
    super.key,
    required this.me,
    required this.partner,
  });

  @override
  State<SendNotificationScreen> createState() => _SendNotificationScreenState();
}

class _SendNotificationScreenState extends State<SendNotificationScreen> {
  final _ctrl = TextEditingController();
  bool _busy = false;
  String? _err;

  Future<void> _send() async {
    final msg = _ctrl.text.trim();
    if (msg.isEmpty) {
      setState(() => _err = 'Pesan tidak boleh kosong');
      return;
    }
    if (msg.length > 200) {
      setState(() => _err = 'Maksimal 200 karakter');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await SupabaseService.sendNotification(
        fromId: widget.me.id,
        toId: widget.partner.id,
        message: msg,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _err = 'Gagal kirim: $e';
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kirim Notif')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F1730),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0x33FFFFFF)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.notifications_active,
                        color: Color(0xFFFF3D6E)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Notif ini akan bunyi + getar + muncul di layar HP ${widget.partner.username}.',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _ctrl,
                maxLines: 4,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Pesan',
                  hintText: 'WOY TIDUR DAH MALEM',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _quick('WOY TIDUR DAH MALEM'),
                  _quick('JANGAN LUPA MAKAN'),
                  _quick('OTW YA'),
                  _quick('SAYANG AKU'),
                  _quick('BABE KANGEN'),
                ],
              ),
              if (_err != null) ...[
                const SizedBox(height: 12),
                Text(_err!, style: const TextStyle(color: Colors.redAccent)),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _send,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: Text(_busy ? 'Mengirim…' : 'Kirim'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quick(String text) {
    return ActionChip(
      label: Text(text, style: const TextStyle(fontSize: 12)),
      onPressed: () => _ctrl.text = text,
      backgroundColor: const Color(0xFF1F1730),
      side: const BorderSide(color: Color(0x33FFFFFF)),
    );
  }
}
