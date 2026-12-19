class AppUser {
  final String id;
  final String username;
  final String? partnerId;
  final String status;
  final String wallpaper;
  final DateTime createdAt;

  AppUser({
    required this.id,
    required this.username,
    this.partnerId,
    this.status = 'Belum diset',
    this.wallpaper = 'default',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'username': username,
        'partner_id': partnerId,
        'status': status,
        'wallpaper': wallpaper,
        'created_at': createdAt.toIso8601String(),
      };

  factory AppUser.fromMap(Map<String, dynamic> m) => AppUser(
        id: m['id'] as String,
        username: m['username'] as String? ?? 'Anonim',
        partnerId: m['partner_id'] as String?,
        status: m['status'] as String? ?? 'Belum diset',
        wallpaper: m['wallpaper'] as String? ?? 'default',
        createdAt: DateTime.tryParse(m['created_at']?.toString() ?? '') ??
            DateTime.now(),
      );
}

class LocationPing {
  final String userId;
  final double lat;
  final double lng;
  final double speedKmh;
  final int battery;
  final bool charging;
  final String activity;
  final DateTime timestamp;

  LocationPing({
    required this.userId,
    required this.lat,
    required this.lng,
    required this.speedKmh,
    required this.battery,
    required this.charging,
    required this.activity,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'id': userId,
        'user_id': userId,
        'lat': lat,
        'lng': lng,
        'speed_kmh': speedKmh,
        'battery': battery,
        'charging': charging,
        'activity': activity,
        'ts': timestamp.toIso8601String(),
      };

  factory LocationPing.fromMap(Map<String, dynamic> m) => LocationPing(
        userId: m['user_id'] as String,
        lat: (m['lat'] as num).toDouble(),
        lng: (m['lng'] as num).toDouble(),
        speedKmh: (m['speed_kmh'] as num?)?.toDouble() ?? 0,
        battery: (m['battery'] as num?)?.toInt() ?? 0,
        charging: m['charging'] as bool? ?? false,
        activity: m['activity'] as String? ?? 'diam',
        timestamp: DateTime.tryParse(m['ts']?.toString() ?? '') ??
            DateTime.now(),
      );

  static String classifySpeed(double kmh) {
    if (kmh < 1.5) return 'diam';
    if (kmh < 6) return 'jalan';
    if (kmh < 90) return 'motor';
    return 'mobil';
  }
}

class CustomNotification {
  final String id;
  final String fromUserId;
  final String toUserId;
  final String message;
  final DateTime createdAt;
  final DateTime? readAt;

  CustomNotification({
    required this.id,
    required this.fromUserId,
    required this.toUserId,
    required this.message,
    required this.createdAt,
    this.readAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'from_user_id': fromUserId,
        'to_user_id': toUserId,
        'message': message,
        'created_at': createdAt.toIso8601String(),
        'read_at': readAt?.toIso8601String(),
      };

  factory CustomNotification.fromMap(Map<String, dynamic> m) =>
      CustomNotification(
        id: m['id'] as String,
        fromUserId: m['from_user_id'] as String,
        toUserId: m['to_user_id'] as String,
        message: m['message'] as String,
        createdAt: DateTime.tryParse(m['created_at']?.toString() ?? '') ??
            DateTime.now(),
        readAt: m['read_at'] == null
            ? null
            : DateTime.tryParse(m['read_at'].toString()),
      );
}
