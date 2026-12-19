import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';
import '../services/supabase_service.dart';
import '../services/location_service.dart';
import 'login_screen.dart';
import 'wallpaper_screen.dart';

class ProfileScreen extends StatefulWidget {
  final AppUser me;
  const ProfileScreen({super.key, required this.me});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameCtrl;
  late AppUser _me;
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    _me = widget.me;
    _nameCtrl = TextEditingController(text: widget.me.username);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await SupabaseService.updateUsername(_me.id, name);
      final updated = await SupabaseService.getUser(_me.id);
      if (!mounted) return;
      setState(() {
        _me = updated ?? _me;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama diperbarui')),
      );
    } catch (e) {
      setState(() {
        _busy = false;
        _err = 'Gagal simpan: $e';
      });
    }
  }

  Future<void> _unpair() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Putuskan Pairing?'),
        content: const Text(
          'Kamu dan pasangan tidak akan saling lihat lokasi lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Putuskan'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await SupabaseService.unpair(_me.id);
    await LocationService().stop();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _logout() async {
    await SupabaseService.unpair(_me.id);
    await LocationService().stop();
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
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
                        blurRadius: 24,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Text(
                    _me.username.substring(0, 1).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _nameCtrl,
                maxLength: 20,
                decoration: const InputDecoration(
                  labelText: 'Nama tampilan',
                  helperText: 'Dipakai di notif ke pasangan',
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _busy ? null : _saveName,
                child: Text(_busy ? 'Menyimpan…' : 'Simpan Nama'),
              ),
              if (_err != null) ...[
                const SizedBox(height: 12),
                Text(_err!, style: const TextStyle(color: Colors.redAccent)),
              ],
              const SizedBox(height: 24),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.wallpaper, color: Color(0xFFFF3D6E)),
                title: const Text('Wallpaper'),
                subtitle: const Text('Ganti background aplikasi'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => WallpaperScreen(me: _me),
                    ),
                  );
                  final updated = await SupabaseService.getUser(_me.id);
                  if (mounted && updated != null) {
                    setState(() => _me = updated);
                  }
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.link_off, color: Colors.redAccent),
                title: const Text(
                  'Putuskan Pairing',
                  style: TextStyle(color: Colors.redAccent),
                ),
                subtitle: const Text('Hentikan share lokasi berdua'),
                onTap: _unpair,
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: _logout,
              ),
              const SizedBox(height: 24),
              const Text(
                'Lovers Style menghormati privasi. Lokasi & baterai HP ini '
                'dibagikan hanya ke pasangan yang tersambung lewat kode pairing. '
                'Bisa diputus kapan saja.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
