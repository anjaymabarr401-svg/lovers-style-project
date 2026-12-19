import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../wallpapers.dart';
import '../widgets/gradient_bg.dart';
import 'pairing_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameCtrl = TextEditingController();
  bool _busy = false;
  String? _err;

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _err = 'Nama tidak boleh kosong');
      return;
    }
    if (name.length > 20) {
      setState(() => _err = 'Nama maksimal 20 karakter');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentUser == null) {
        await client.auth.signInAnonymously();
      }
      final uid = client.auth.currentUser?.id;
      if (uid == null) throw Exception('Gagal membuat sesi');

      await SupabaseService.upsertUser(id: uid, username: name);
      final me = await SupabaseService.getUser(uid);
      if (!mounted) return;
      if (me == null) throw Exception('User tidak ditemukan');

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => PairingScreen(me: me)),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _err = 'Gagal login: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBg(
        wallpaperId: 'default',
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF3D6E), Color(0xFFB43CFF)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF3D6E).withOpacity(0.4),
                            blurRadius: 30,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.favorite,
                        size: 50,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Lovers Style',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Couple tracker, dengan izin berdua.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 44),
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama kamu',
                        hintText: 'Contoh: Ola',
                      ),
                      textCapitalization: TextCapitalization.words,
                      maxLength: 20,
                      onSubmitted: (_) => _submit(),
                    ),
                    if (_err != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _err!,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _busy ? null : _submit,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.arrow_forward),
                      label: Text(_busy ? 'Memproses…' : 'Mulai'),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Lokasi & baterai HP ini akan dibagikan ke pasangan yang tersambung lewat pairing.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white38, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
