import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'theme.dart';
import 'models.dart';
import 'services/supabase_service.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'screens/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );
  await NotificationService().init();
  await NotificationService().requestPermissions();
  await LocationService().ensurePermissions();

  final client = Supabase.instance.client;
  if (client.auth.currentUser == null) {
    try {
      await client.auth.signInAnonymously();
    } catch (_) {}
  }

  final uid = client.auth.currentUser?.id;
  if (uid != null) {
    final existing = await SupabaseService.getUser(uid);
    if (existing == null) {
      final handle = 'guest${uid.substring(0, 6).toLowerCase()}';
      await SupabaseService.upsertUser(
        id: uid,
        username: 'Guest',
        handle: handle,
      );
    }
    try {
      await LocationService().startTracking(uid);
    } catch (_) {}
  }

  runApp(const LoversStyleApp());
}

class LoversStyleApp extends StatelessWidget {
  const LoversStyleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lovers Style',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const _BootRouter(),
    );
  }
}

class _BootRouter extends StatefulWidget {
  const _BootRouter();

  @override
  State<_BootRouter> createState() => _BootRouterState();
}

class _BootRouterState extends State<_BootRouter> {
  AppUser? _me;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    final me = await SupabaseService.getUser(uid);
    if (!mounted) return;
    setState(() {
      _me = me;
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
    if (_me == null) {
      return const Scaffold(
        body: Center(child: Text('Gagal memuat akun. Tutup lalu buka ulang.')),
      );
    }
    return HomeShell(me: _me!);
  }
}
