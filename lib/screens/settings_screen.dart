import 'package:flutter/material.dart';
import '../models.dart';
import '../services/native_service.dart';
import '../services/settings_service.dart';
import '../widgets/gradient_bg.dart';

class SettingsScreen extends StatefulWidget {
  final AppUser me;
  const SettingsScreen({super.key, required this.me});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  UserSettings _s = const UserSettings();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await SettingsService.load(widget.me.id);
    if (!mounted) return;
    setState(() {
      _s = s;
      _loading = false;
    });
  }

  Future<void> _save(UserSettings ns) async {
    setState(() => _s = ns);
    await SettingsService.save(widget.me.id, ns);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Pengaturan')),
      body: GradientBg(
        wallpaperId: widget.me.wallpaper,
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 70, 16, 24),
                  children: [
                    _section('Notifikasi'),
                    _tile(
                      icon: Icons.music_note,
                      title: 'Suara Notifikasi',
                      subtitle: _soundLabel(_s.notifSound),
                      onTap: _pickSound,
                    ),
                    SwitchListTile(
                      value: _s.vibrateEnabled,
                      onChanged: (v) => _save(_s.copyWith(vibrateEnabled: v)),
                      title: const Text('Getar saat notif masuk'),
                      secondary: const Icon(Icons.vibration),
                    ),
                    const SizedBox(height: 16),
                    _section('Privasi'),
                    SwitchListTile(
                      value: _s.isPrivate,
                      onChanged: (v) => _save(_s.copyWith(isPrivate: v)),
                      title: const Text('Akun Private (Anonim)'),
                      subtitle: const Text(
                        'Di Threads publik, nama & foto lu jadi "Anonim".',
                      ),
                      secondary: const Icon(Icons.visibility_off),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await NativeService.playNotifSound(_s.notifSound);
                        await NativeService.vibrate(enabled: _s.vibrateEnabled);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Tes notif dijalankan')),
                        );
                      },
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Tes Suara & Getar'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 8),
        child: Text(
          t.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            letterSpacing: 1.4,
            color: Colors.white54,
            fontWeight: FontWeight.w700,
          ),
        ),
      );

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFFFF3D6E)),
      title: Text(title),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  String _soundLabel(String s) {
    if (s == 'default') return 'Default sistem';
    if (s.contains('ting1')) return 'Ting 1 (MP3)';
    if (s.contains('ting2')) return 'Ting 2 (MP3)';
    return s;
  }

  Future<void> _pickSound() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF15101E),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text('Pilih suara notifikasi'),
              dense: true,
            ),
            _soundItem(ctx, 'default', 'Default sistem'),
            _soundItem(ctx, 'asset:sounds/ting1.mp3', 'Ting 1 (MP3)'),
            _soundItem(ctx, 'asset:sounds/ting2.mp3', 'Ting 2 (MP3)'),
          ],
        ),
      ),
    );
    if (chosen != null) {
      await _save(_s.copyWith(notifSound: chosen));
      await NativeService.playNotifSound(chosen);
    }
  }

  Widget _soundItem(BuildContext ctx, String value, String label) {
    return ListTile(
      title: Text(label),
      trailing: _s.notifSound == value
          ? const Icon(Icons.check, color: Color(0xFFFF3D6E))
          : null,
      onTap: () => Navigator.pop(ctx, value),
    );
  }
}
