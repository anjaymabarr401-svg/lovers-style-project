import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models.dart';
import '../services/supabase_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../theme.dart';
import '../widgets/incoming_notif_dialog.dart';
import '../widgets/status_card.dart';
import 'profile_screen.dart';
import 'send_notification_screen.dart';
import 'set_status_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppUser me;
  const HomeScreen({super.key, required this.me});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MapController _mapCtrl = MapController();
  AppUser? _me;
  AppUser? _partner;
  LocationPing? _partnerPing;
  LocationPing? _myPing;

  StreamSubscription<AppUser>? _meSub;
  StreamSubscription<AppUser>? _partnerSub;
  StreamSubscription<LocationPing>? _partnerLocSub;
  StreamSubscription<List<CustomNotification>>? _notifSub;
  final Set<String> _shownNotifIds = {};
  bool _mapReady = false;
  bool _initialMoveDone = false;

  @override
  void initState() {
    super.initState();
    _me = widget.me;
    _boot();
  }

  Future<void> _boot() async {
    final myId = widget.me.id;
    final partnerId = widget.me.partnerId;
    if (partnerId == null) return;

    final me = await SupabaseService.getUser(myId);
    final partner = await SupabaseService.getUser(partnerId);
    final partnerLoc = await SupabaseService.getLastLocation(partnerId);
    final myLoc = await SupabaseService.getLastLocation(myId);

    if (!mounted) return;
    setState(() {
      _me = me ?? widget.me;
      _partner = partner;
      _partnerPing = partnerLoc;
      _myPing = myLoc;
    });

    _meSub = SupabaseService.watchUser(myId).listen((u) {
      if (mounted) setState(() => _me = u);
    }, onError: (_) {});

    _partnerSub = SupabaseService.watchUser(partnerId).listen((u) {
      if (mounted) setState(() => _partner = u);
    }, onError: (_) {});

    _partnerLocSub = SupabaseService.watchLocation(partnerId).listen((p) {
      if (!mounted) return;
      setState(() => _partnerPing = p);
      if (_mapReady) {
        _mapCtrl.move(LatLng(p.lat, p.lng), _mapCtrl.camera.zoom);
      }
    }, onError: (_) {});

    _notifSub = SupabaseService.watchNotifications(myId).listen((list) {
      for (final n in list) {
        if (n.readAt != null) continue;
        if (_shownNotifIds.contains(n.id)) continue;
        _shownNotifIds.add(n.id);
        _handleIncoming(n);
      }
    });
  }

  Future<void> _handleIncoming(CustomNotification n) async {
    final from = await SupabaseService.getUser(n.fromUserId);
    final fromName = from?.username ?? 'Pasangan';
    await NotificationService().showPartnerAlert(
      title: 'Pesan dari $fromName',
      body: n.message,
    );
    await SupabaseService.markNotificationRead(n.id);
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => IncomingNotifDialog(
        notification: n,
        fromName: fromName,
      ),
    );
  }

  LatLng _initialCenter() {
    if (_partnerPing != null) {
      return LatLng(_partnerPing!.lat, _partnerPing!.lng);
    }
    return const LatLng(-6.2, 106.8166);
  }

  @override
  void dispose() {
    _meSub?.cancel();
    _partnerSub?.cancel();
    _partnerLocSub?.cancel();
    _notifSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wallpaper = _me?.wallpaper ?? 'default';
    final partnerLatLng = _partnerPing != null
        ? LatLng(_partnerPing!.lat, _partnerPing!.lng)
        : null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Lovers Style',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            foreground: Paint()
              ..shader = const LinearGradient(
                colors: [Color(0xFFFF3D6E), Color(0xFFB43CFF)],
              ).createShader(const Rect.fromLTWH(0, 0, 200, 30)),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(me: _me ?? widget.me),
                ),
              );
              final me = await SupabaseService.getUser(widget.me.id);
              if (mounted) setState(() => _me = me ?? _me);
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Peta di belakang
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapCtrl,
              options: MapOptions(
                initialCenter: _initialCenter(),
                initialZoom: 15.5,
                onMapReady: () {
                  _mapReady = true;
                  if (!_initialMoveDone && _partnerPing != null) {
                    _mapCtrl.move(
                      LatLng(_partnerPing!.lat, _partnerPing!.lng),
                      15.5,
                    );
                    _initialMoveDone = true;
                  }
                },
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.loversstyle.app',
                  tileProvider: NetworkTileProvider(),
                ),
                MarkerLayer(
                  markers: [
                    if (_myPing != null)
                      Marker(
                        point: LatLng(_myPing!.lat, _myPing!.lng),
                        width: 22,
                        height: 22,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF5C9CFF),
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black54,
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (partnerLatLng != null)
                      Marker(
                        point: partnerLatLng,
                        width: 28,
                        height: 28,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFFF3D6E),
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black54,
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Overlay gradient bawah biar UI terbaca
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.35),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withOpacity(0.65),
                    ],
                    stops: const [0.0, 0.25, 0.65, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Status card di bawah peta
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 72, 14, 14),
              child: Align(
                alignment: Alignment.topCenter,
                child: StatusCard(
                  partner: _partner,
                  ping: _partnerPing,
                  myPing: _myPing,
                ),
              ),
            ),
          ),

          // Tombol aksi bawah
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: _actionButton(
                        icon: Icons.send,
                        label: 'Kirim Notif',
                        color: const Color(0xFFFF3D6E),
                        onTap: () async {
                          final partner = _partner;
                          if (partner == null) return;
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SendNotificationScreen(
                                me: _me ?? widget.me,
                                partner: partner,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _actionButton(
                        icon: Icons.edit_note,
                        label: 'Status',
                        color: const Color(0xFFB43CFF),
                        onTap: () async {
                          final me = _me;
                          if (me == null) return;
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SetStatusScreen(me: me),
                            ),
                          );
                          final updated =
                              await SupabaseService.getUser(widget.me.id);
                          if (mounted) setState(() => _me = updated ?? _me);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _actionButton(
                        icon: Icons.my_location,
                        label: 'Ke Pasangan',
                        color: const Color(0xFF5C9CFF),
                        onTap: () {
                          if (_partnerPing != null) {
                            _mapCtrl.move(
                              LatLng(_partnerPing!.lat, _partnerPing!.lng),
                              16.5,
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xDD15101E),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withOpacity(0.35)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
