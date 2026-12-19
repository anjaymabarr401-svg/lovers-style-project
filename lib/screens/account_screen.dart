import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';
import '../services/supabase_service.dart';
import '../services/location_service.dart';

class AccountScreen extends StatefulWidget {
  final AppUser me;
  const AccountScreen({super.key, required this.me});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _emailCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  bool _busy = false;
  String? _err;
  String? _ok;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pwCtrl.dispose();
    super.dispose();
  }

  bool get _isGuest {
    final u = Supabase.instance.client.auth.currentUser;
    return u?.isAnonymous ?? true;
  }

  Future<void> _upgrade() async {
    final email = _emailCtrl.text.trim();
    final pw = _pwCtrl.text;
    if (email.isEmpty || pw.length < 6) {
      setState(() => _err = 'Email valid & password min 6 karakter');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
      _ok = null;
    });
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(email: email, password: pw),
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _ok = 'Akun berhasil di-upgrade. Cek email untuk verifikasi.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _err = 'Gagal: $e';
      });
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text(
          'Kalau kamu masih Guest, akun & data pairing bakal hilang. '
          'Kalau sudah upgrade (email), data aman dan bisa login ulang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    await SupabaseService.unpair(widget.me.id);
    await LocationService().stop();
    await Supabase.instance.client.auth.signOut();

    // Setelah logout → bikin guest baru
    await Supabase.instance.client.auth.signInAnonymously();
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid != null) {
      final handle = 'guest${uid.substring(0, 6).toLowerCase()}';
      await SupabaseService.upsertUser(
        id: uid,
        username: 'Guest',
        handle: handle,
      );
      await LocationService().startTracking(uid);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final email = user?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F1730),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0x33FFFFFF)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _isGuest ? Icons.person_outline : Icons.verified_user,
                          color: _isGuest
                              ? Colors.orangeAccent
                              : const Color(0xFF3DDC84),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isGuest ? 'Mode Guest' : 'Akun Member',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isGuest
                          ? 'Data kamu tersimpan di perangkat ini aja. '
                              'Kalau app dihapus / HP hilang, akun ikut hilang.'
                          : 'Kamu login sebagai $email. Data aman & bisa login ulang.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (_isGuest) ...[
                const Text(
                  'Upgrade ke Akun Member',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Data & pairing kamu tetap sama. Cuma ditambah email+password.',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'kamu@email.com',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pwCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    hintText: 'Minimal 6 karakter',
                  ),
                ),
                if (_err != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _err!,
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ],
                if (_ok != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _ok!,
                    style: const TextStyle(color: Color(0xFF3DDC84)),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _busy ? null : _upgrade,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upgrade),
                  label: Text(_busy ? 'Memproses…' : 'Upgrade Akun'),
                ),
              ],
              const SizedBox(height: 24),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                ),
                onPressed: _logout,
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
