import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';

class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> upsertUser({
    required String id,
    required String username,
    String? handle,
  }) async {
    await client.from('users').upsert({
      'id': id,
      'username': username,
      if (handle != null) 'handle': handle,
      'updated_at': DateTime.now().toIso8601String(),
    }, onConflict: 'id');
  }

  static Future<AppUser?> getUser(String id) async {
    final data =
        await client.from('users').select().eq('id', id).maybeSingle();
    if (data == null) return null;
    return AppUser.fromMap(data);
  }

  static Future<bool> isHandleTaken(String handle, String excludeId) async {
    final data = await client
        .from('users')
        .select('id')
        .ilike('handle', handle)
        .neq('id', excludeId)
        .limit(1);
    return (data as List).isNotEmpty;
  }

  static Future<bool> isDeveloperHandle(String handle) async {
    final data = await client
        .from('developers')
        .select('handle')
        .ilike('handle', handle)
        .maybeSingle();
    return data != null;
  }

  static Future<void> updateProfile({
    required String id,
    required String username,
    required String handle,
    required String bio,
    required String link,
    String? avatarUrl,
    String? bannerUrl,
    required bool verified,
    required bool developer,
  }) async {
    await client.from('users').update({
      'username': username,
      'handle': handle,
      'bio': bio,
      'link': link,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      if (bannerUrl != null) 'banner_url': bannerUrl,
      'is_verified': verified,
      'is_developer': developer,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  static Future<void> updateUsername(String id, String username) async {
    await client
        .from('users')
        .update({'username': username})
        .eq('id', id);
  }

  static Future<void> updateStatus(String id, String status) async {
    await client
        .from('users')
        .update({'status': status})
        .eq('id', id);
  }

  static Future<void> updateWallpaper(String id, String wallpaper) async {
    await client
        .from('users')
        .update({'wallpaper': wallpaper})
        .eq('id', id);
  }

  static Future<String> uploadImage({
    required String bucket,
    required String path,
    required List<int> bytes,
  }) async {
    await client.storage.from(bucket).uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: const FileOptions(upsert: true),
        );
    return client.storage.from(bucket).getPublicUrl(path);
  }

  static Future<void> createPairingCode(String code, String ownerId) async {
    await client.from('pairing_codes').upsert({
      'code': code,
      'owner_id': ownerId,
      'expires_at':
          DateTime.now().add(const Duration(minutes: 10)).toIso8601String(),
    });
  }

  static Future<String?> consumePairingCode(String code, String joinerId) async {
    final data = await client
        .from('pairing_codes')
        .select()
        .eq('code', code)
        .maybeSingle();
    if (data == null) return null;

    final ownerId = data['owner_id'] as String;
    if (ownerId == joinerId) return null;
    final expires = DateTime.tryParse(data['expires_at']?.toString() ?? '');
    if (expires == null || DateTime.now().isAfter(expires)) return null;

    await client.from('users').update({'partner_id': joinerId}).eq('id', ownerId);
    await client.from('users').update({'partner_id': ownerId}).eq('id', joinerId);
    await client.from('pairing_codes').delete().eq('code', code);
    return ownerId;
  }

  static Future<void> unpair(String userId) async {
    final me = await getUser(userId);
    final partnerId = me?.partnerId;
    await client.from('users').update({'partner_id': null}).eq('id', userId);
    if (partnerId != null) {
      await client
          .from('users')
          .update({'partner_id': null})
          .eq('id', partnerId);
    }
  }

  static Stream<AppUser> watchUser(String userId) {
    return client
        .from('users')
        .stream(primaryKey: ['id'])
        .eq('id', userId)
        .map((rows) {
          if (rows.isEmpty) throw StateError('no user');
          return AppUser.fromMap(rows.first);
        });
  }

  static Future<void> pushLocation(LocationPing ping) async {
    await client.from('location_pings').upsert(ping.toMap(), onConflict: 'id');
  }

  static Stream<LocationPing> watchLocation(String userId) {
    return client
        .from('location_pings')
        .stream(primaryKey: ['id'])
        .eq('id', userId)
        .map((rows) {
          if (rows.isEmpty) throw StateError('no ping');
          return LocationPing.fromMap(rows.first);
        });
  }

  static Future<LocationPing?> getLastLocation(String userId) async {
    final data = await client
        .from('location_pings')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;
    return LocationPing.fromMap(data);
  }

  static Future<void> sendNotification({
    required String fromId,
    required String toId,
    required String message,
  }) async {
    await client.from('custom_notifications').insert({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'from_user_id': fromId,
      'to_user_id': toId,
      'message': message,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Stream<List<CustomNotification>> watchNotifications(String toUserId) {
    return client
        .from('custom_notifications')
        .stream(primaryKey: ['id'])
        .eq('to_user_id', toUserId)
        .map((rows) => rows.map(CustomNotification.fromMap).toList());
  }

  static Future<void> markNotificationRead(String id) async {
    await client
        .from('custom_notifications')
        .update({'read_at': DateTime.now().toIso8601String()}).eq('id', id);
  }
}
