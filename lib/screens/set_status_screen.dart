import 'package:flutter/material.dart';
import '../models.dart';
import '../services/supabase_service.dart';

class SetStatusScreen extends StatefulWidget {
  final AppUser me;
  const SetStatusScreen({super.key, required this.me});

  @override
  State<SetStatusScreen> createState() => _SetStatusScreenState();
}

class _SetStatusScreenState extends State<SetStatusScreen> {
  final _ctrl = TextEditingController();
  bool _busy = false;
  String? _err;

  static const _presets = [
    'Lagi di rumah',
    'Lagi di kampus',
    'Lagi kerja',
    'Lagi sama temen',
    'Lagi di jalan',
    'Lagi di kos',
    'Lagi makan',
    'Lagi tidur',
    'Lagi sibuk',
  ];

  @override
  void initState() {
    super.initState();
    _ctrl.text = widget.me.status == 'Belum diset' ? '' : widget.me.status;
  }

  Future<void> _save() async {
    final status = _ctrl.text.trim();
    if (status.isEmpty) {
      setState(() => _err = 'Status tidak boleh kosong');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await SupabaseService.updateStatus(widget.me.id, status);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _err = 'Gagal simpan: $e';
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
      appBar: AppBar(title: const Text('Status Kamu')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Biar pasangan tahu kamu lagi dimana / sama siapa.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _ctrl,
                maxLength: 40,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  hintText: 'Contoh: Lagi sama temen di cafe',
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cepat:',
                style: TextStyle(fontSize: 13, color: Colors.white70),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _presets.map((s) {
                  return ActionChip(
                    label: Text(s, style: const TextStyle(fontSize: 12)),
                    onPressed: () => _ctrl.text = s,
                    backgroundColor: const Color(0xFF1F1730),
                    side: const BorderSide(color: Color(0x33FFFFFF)),
                  );
                }).toList(),
              ),
              if (_err != null) ...[
                const SizedBox(height: 12),
                Text(_err!, style: const TextStyle(color: Colors.redAccent)),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(_busy ? 'Menyimpan…' : 'Simpan Status'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
