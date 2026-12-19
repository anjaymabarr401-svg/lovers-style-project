import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models.dart';
import '../services/supabase_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../services/native_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/incoming_notif_dialog.dart';
import '../widgets/status_card.dart';
import 'pairing_screen.dart';
import 'send_notification_screen.dart';
import 'set_status_screen.dart';

class PartnerTab extends StatefulWidget {
  final AppUser me;
  const PartnerTab({super.key, required this.me});

  @override
  State<PartnerTab> createState() => _PartnerTabState();
}

class _PartnerTabState extends State<PartnerTab> {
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

  @override
  void initState() {
    super.initState();
    _me = widget.me;
    _boot();
  }

  Future<void> _boot() async {
    final myId = widget.me.id;
    final me = await SupabaseService.getUser(myId);
    if (!mounted) return;
    setState(() => _me = me ?? widget.me);

    _meSub = SupabaseService.watchUser(myId).listen((u) {
      if (!mounted) return;
      setState(() => _me = u);
      if (u.partnerId != null && _partner == null) {
        _setupPartner(u.partnerId!);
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

    if ((me ?? widget.me).partnerId != null) {
      _setupPartner((me ?? widget.me).partnerId!);
    }
  }

  Future<void> _setupPartner(String partnerId) async {
    final partner = await SupabaseService.getUser(partnerId);
    final partnerLoc = await SupabaseService.getLastLocation(partnerId);
    final myLoc = await SupabaseService.getLastLocation(widget.me.id);
    if (!mounted) return;
    setState(() {
      _partner = partner;
      _partnerPing = partnerLoc;
      _myPing = myLoc;
    });

    _partnerSub?.cancel();
    _partnerSub = SupabaseService.watchUser(partnerId).listen((u) {
      if (mounted) setState(() => _partner = u);
    }, onError: (_) {});

    _partnerLocSub?.cancel();
    _partnerLocSub = SupabaseService.watchLocation(partnerId).listen((p) {
      if (!mounted) return;
      setState(() => _partnerPing = p);
      if (_mapReady) {
        _mapCtrl.move(LatLng(p.lat, p.lng), _mapCtrl.camera.zoom);
      }
    }, onError: (_) {});
  }

  Future<void> _handleIncoming(CustomNotification n) async {
    final from = await SupabaseService.getUser(n.fromUserId);
    final fromName = from?.username ?? 'Pasangan';
    final settings = await SettingsService.load(widget.me.id);
    await NativeService.playNotifSound(settings.notifSound);
    await NativeService.vibrate(enabled: settings.vibrateEnabled);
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
    final me = _me ?? widget.me;
    if (me.partnerId == null) {
      return PairingScreen(me: me);
    }

    final partnerLatLng = _partnerPing != null
        ? LatLng(_partnerPing!.lat, _partnerPing!.lng)
        : null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Partner')),
      body: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapCtrl,
              options: MapOptions(
                initialCenter: partnerLatLng ?? const LatLng(-6.2, 106.8166),
                initialZoom: 15.5,
                onMapReady: () {
                  _mapReady = true;
                  if (partnerLatLng != null) {
                    _mapCtrl.move(partnerLatLng, 15.5);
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
                ),
                MarkerLayer(
                  markers: [
                    if (_myPing != null)
                      Marker(
                        point: LatLng(_myPing!.lat, _myPing!.lng),
                        width: 24,
                        height: 24,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF5C9CFF),
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                    if (partnerLatLng != null)
                      Marker(
                        point: partnerLatLng,
                        width: 30,
                        height: 30,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFFF3D6E),
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 68, 14, 0),
              child: Align(
                alignment: Alignment.topCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StatusCard(
                      partner: _partner,
                      ping: _partnerPing,
                      myPing: _myPing,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _miniAction(
                            icon: Icons.send,
                            label: 'Kirim Notif',
                            color: const Color(0xFFFF3D6E),
                            onTap: () async {
                              final partner = _partner;
                              if (partner == null) return;
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => SendNotificationScreen(
                                    me: me,
                                    partner: partner,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _miniAction(
                            icon: Icons.edit_note,
                            label: 'Set Status',
                            color: const Color(0xFFB43CFF),
                            onTap: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => SetStatusScreen(me: me),
                                ),
                              );
                              final updated =
                                  await SupabaseService.getUser(me.id);
                              if (mounted && updated != null) {
                                setState(() => _me = updated);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _miniAction(
                            icon: Icons.my_location,
                            label: 'Ke Pasangan',
                            color: const Color(0xFF5C9CFF),
                            onTap: () {
                              if (partnerLatLng != null) {
                                _mapCtrl.move(partnerLatLng, 16.5);
                              }
                            },
                          ),
                        ),
                      ],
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

  Widget _miniAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        radius: 18,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
