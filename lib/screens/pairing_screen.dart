import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models.dart';
import '../services/supabase_service.dart';
import '../services/location_service.dart';
import '../widgets/gradient_bg.dart';
import 'home_shell.dart';
import 'profile_screen.dart';

class PairingScreen extends StatefulWidget {
  final AppUser me;
  const PairingScreen({super.key, required this.me});

  @override
  State<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends State<PairingScreen> {
  final _codeCtrl = TextEditingController();
  late AppUser _me;
  String? _myCode;
  String? _err;
  bool _busy = false;
  bool _generating = false;
  StreamSubscription<AppUser>? _userSub;

  static String _genCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  @override
  void initState() {
    super.initState();
    _me = widget.me;
    _userSub = SupabaseService.watchUser(_me.id).listen((u) {
      if (u.partnerId != null) {
        _onPaired(u);
      }
    }, onError: (_) {});
  }

  Future<void> _onPaired(AppUser refreshed) async {
    await _userSub?.cancel();
    await LocationService().startTracking(refreshed.id);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => HomeShell(me: refreshed)),
      (_) => false,
    );
  }

  Future<void> _generate() async {
    setState(() {
      _generating = true;
      _err = null;
    });
    try {
      final code = _genCode();
      await SupabaseService.createPairingCode(code, _me.id);
      if (!mounted) return;
      setState(() {
        _myCode = code;
        _generating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        _err = 'Gagal membuat kode: $e';
      });
    }
  }

  Future<void> _join() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.length != 6) {
      setState(() => _err = 'Kode harus 6 karakter');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final partnerId = await SupabaseService.consumePairingCode(code, _me.id);
      if (partnerId == null) {
        setState(() {
          _busy = false;
          _err = 'Kode salah atau kadaluarsa';
        });
        return;
      }
      final me = await SupabaseService.getUser(_me.id);
      if (!mounted || me == null) return;
      await _userSub?.cancel();
      await LocationService().startTracking(me.id);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => HomeShell(me: me)),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _err = 'Gagal pairing: $e';
      });
    }
  }

  @override
  void dispose() {
    _userSub?.cancel();
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBg(
        wallpaperId: _me.wallpaper,
        child: SafeArea(
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 28),
                    const Text(
                      'Pairing Pasangan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Satu orang buat kode, satu orang masukin. Cukup sekali.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xCC15101E),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.vpn_key, color: Color(0xFFFF3D6E), size: 20),
                              SizedBox(width: 8),
                              Text(
                                'A. Buat kode untuk pasangan',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (_myCode != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 22),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1F1730),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFFF3D6E),
                                  width: 2,
                                ),
                              ),
                              child: Text(
                                _myCode!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 42,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 8,
                                  color: Color(0xFFFF3D6E),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: _myCode!));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Kode disalin')),
                                );
                              },
                              icon: const Icon(Icons.copy, size: 18),
                              label: const Text('Copy Kode'),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () {
                                setState(() => _myCode = null);
                              },
                              child: const Text('Buat kode baru'),
                            ),
                          ] else
                            FilledButton.tonalIcon(
                              onPressed: _generating ? null : _generate,
                              icon: const Icon(Icons.refresh),
                              label: Text(_generating ? 'Membuat…' : 'Buat Kode'),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Row(
                      children: [
                        Expanded(child: Divider(color: Colors.white24)),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text('ATAU', style: TextStyle(color: Colors.white54)),
                        ),
                        Expanded(child: Divider(color: Colors.white24)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xCC15101E),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.login, color: Color(0xFFB43CFF), size: 20),
                              SizedBox(width: 8),
                              Text(
                                'B. Masukin kode dari pasangan',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _codeCtrl,
                            textCapitalization: TextCapitalization.characters,
                            maxLength: 6,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 28,
                              letterSpacing: 10,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'ABCDEF',
                              counterText: '',
                            ),
                          ),
                          const SizedBox(height: 8),
                          FilledButton.icon(
                            onPressed: _busy ? null : _join,
                            icon: _busy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.link),
                            label: Text(_busy ? 'Menyambung…' : 'Sambungkan'),
                          ),
                        ],
                      ),
                    ),
                    if (_err != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _err!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ],
                  ],
                ),
              ),
              Positioned(
                top: 4,
                right: 8,
                child: IconButton.filledTonal(
                  icon: const Icon(Icons.person),
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProfileTikTokScreen(
                          me: _me,
                          onUserUpdated: (u) {
                            if (mounted) setState(() => _me = u);
                          },
                        ),
                      ),
                    );
                    final updated = await SupabaseService.getUser(_me.id);
                    if (mounted && updated != null) {
                      setState(() => _me = updated);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
