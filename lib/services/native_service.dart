import 'package:flutter/services.dart';

class NativeService {
  static const _ch = MethodChannel('lovers_style/native');

  static Future<void> playNotifSound(String sound) async {
    try {
      await _ch.invokeMethod('playNotifSound', {'sound': sound});
    } catch (_) {}
  }

  static Future<void> stopSound() async {
    try {
      await _ch.invokeMethod('stopSound');
    } catch (_) {}
  }

  static Future<void> vibrate({bool enabled = true}) async {
    if (!enabled) return;
    try {
      await _ch.invokeMethod('vibrate');
    } catch (_) {}
  }
}
