import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'theme.dart';
import 'services/supabase_service.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'screens/login_screen.dart';
import 'screens/pairing_screen.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );
  await NotificationService().init();
  await NotificationService().requestPermissions();
  await LocationService().ensurePermissions();

  final session = Supabase.instance.client.auth.currentSession;
  runApp(LoversStyleApp(loggedIn: session != null));
}

class LoversStyleApp extends StatelessWidget {
  final bool loggedIn;
  const LoversStyleApp({super.key, required this.loggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lovers Style',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: loggedIn ? const _BootRouter() : const LoginScreen(),
    );
  }
}

class _BootRouter extends StatefulWidget {
  const _BootRouter();

  @override
  State<_BootRouter> createState() => _BootRouterState();
}

class _BootRouterState extends State<_BootRouter> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      }
      return;
    }
    final me = await SupabaseService.getUser(uid);
    if (!mounted) return;
    if (me == null) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
      return;
    }
    await LocationService().startTracking(uid);
    if (!mounted) return;
    if (me.partnerId == null) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => PairingScreen(me: me)),
        (_) => false,
      );
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => HomeScreen(me: me)),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
