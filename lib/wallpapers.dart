import 'package:flutter/material.dart';

class Wallpaper {
  final String id;
  final String name;
  final List<Color> colors;
  const Wallpaper({required this.id, required this.name, required this.colors});
}

const List<Wallpaper> kWallpapers = [
  Wallpaper(
    id: 'default',
    name: 'Merah Ungu',
    colors: [Color(0xFF3D0020), Color(0xFF1A0A2E), Color(0xFF0A0A0F)],
  ),
  Wallpaper(
    id: 'crimson',
    name: 'Crimson',
    colors: [Color(0xFF6B0015), Color(0xFF2A0025), Color(0xFF050005)],
  ),
  Wallpaper(
    id: 'violet',
    name: 'Violet',
    colors: [Color(0xFF2A0040), Color(0xFF450030), Color(0xFF100010)],
  ),
  Wallpaper(
    id: 'ember',
    name: 'Ember',
    colors: [Color(0xFF5A0020), Color(0xFF200025), Color(0xFF000008)],
  ),
  Wallpaper(
    id: 'midnight',
    name: 'Midnight',
    colors: [Color(0xFF1A0025), Color(0xFF080010), Color(0xFF000000)],
  ),
  Wallpaper(
    id: 'blood',
    name: 'Blood',
    colors: [Color(0xFF8B0000), Color(0xFF380020), Color(0xFF000000)],
  ),
];

Wallpaper getWallpaper(String id) {
  return kWallpapers.firstWhere(
    (w) => w.id == id,
    orElse: () => kWallpapers.first,
  );
}
