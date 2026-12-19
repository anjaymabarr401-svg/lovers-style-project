import 'dart:async';
import 'package:battery_plus/battery_plus.dart';
import 'package:geolocator/geolocator.dart';
import '../models.dart';
import 'supabase_service.dart';

class LocationService {
  static final LocationService _inst = LocationService._();
  factory LocationService() => _inst;
  LocationService._();

  StreamSubscription<Position>? _sub;
  final Battery _battery = Battery();
  bool _charging = false;
  StreamSubscription<BatteryState>? _battSub;

  Future<bool> ensurePermissions() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    return perm == LocationPermission.whileInUse ||
        perm == LocationPermission.always;
  }

  Future<void> startTracking(String userId) async {
    await _battSub?.cancel();
    _battSub = _battery.onBatteryStateChanged.listen((s) {
      _charging = s == BatteryState.charging || s == BatteryState.full;
    });

    await _sub?.cancel();
    _sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((pos) async {
      final kmh = pos.speed <= 0 ? 0.0 : pos.speed * 3.6;
      final battery = await _battery.batteryLevel;
      final ping = LocationPing(
        userId: userId,
        lat: pos.latitude,
        lng: pos.longitude,
        speedKmh: kmh,
        battery: battery,
        charging: _charging,
        activity: LocationPing.classifySpeed(kmh),
        timestamp: DateTime.now(),
      );
      try {
        await SupabaseService.pushLocation(ping);
      } catch (_) {}
    });
  }

  Future<LocationPing?> currentOnce(String userId) async {
    final pos =
        await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    final kmh = pos.speed <= 0 ? 0.0 : pos.speed * 3.6;
    final battery = await _battery.batteryLevel;
    return LocationPing(
      userId: userId,
      lat: pos.latitude,
      lng: pos.longitude,
      speedKmh: kmh,
      battery: battery,
      charging: _charging,
      activity: LocationPing.classifySpeed(kmh),
      timestamp: DateTime.now(),
    );
  }

  Future<void> stop() async {
    await _sub?.cancel();
    await _battSub?.cancel();
  }

  static double distanceMeters(
      double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
  }
}
