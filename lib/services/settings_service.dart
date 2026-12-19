import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserSettings {
  final String notifSound;
  final bool vibrateEnabled;
  final bool isPrivate;

  const UserSettings({
    this.notifSound = 'default',
    this.vibrateEnabled = true,
    this.isPrivate = true,
  });

  UserSettings copyWith({
    String? notifSound,
    bool? vibrateEnabled,
    bool? isPrivate,
  }) =>
      UserSettings(
        notifSound: notifSound ?? this.notifSound,
        vibrateEnabled: vibrateEnabled ?? this.vibrateEnabled,
        isPrivate: isPrivate ?? this.isPrivate,
      );
}

class SettingsService {
  static const _kSound = 'notif_sound';
  static const _kVib = 'vibrate_enabled';
  static const _kPriv = 'is_private';

  static Future<UserSettings> load(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final local = UserSettings(
      notifSound: prefs.getString(_kSound) ?? 'default',
      vibrateEnabled: prefs.getBool(_kVib) ?? true,
      isPrivate: prefs.getBool(_kPriv) ?? true,
    );

    try {
      final row = await Supabase.instance.client
          .from('users')
          .select('notif_sound, vibrate_enabled, is_private')
          .eq('id', userId)
          .maybeSingle();
      if (row != null) {
        final s = UserSettings(
          notifSound: row['notif_sound']?.toString() ?? local.notifSound,
          vibrateEnabled: row['vibrate_enabled'] as bool? ?? local.vibrateEnabled,
          isPrivate: row['is_private'] as bool? ?? local.isPrivate,
        );
        await prefs.setString(_kSound, s.notifSound);
        await prefs.setBool(_kVib, s.vibrateEnabled);
        await prefs.setBool(_kPriv, s.isPrivate);
        return s;
      }
    } catch (_) {}

    return local;
  }

  static Future<void> save(String userId, UserSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSound, s.notifSound);
    await prefs.setBool(_kVib, s.vibrateEnabled);
    await prefs.setBool(_kPriv, s.isPrivate);

    try {
      await Supabase.instance.client.from('users').update({
        'notif_sound': s.notifSound,
        'vibrate_enabled': s.vibrateEnabled,
        'is_private': s.isPrivate,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
    } catch (_) {}
  }
}
