import 'package:flutter/material.dart';
import '../wallpapers.dart';

class GradientBg extends StatelessWidget {
  final String wallpaperId;
  final Widget child;
  const GradientBg({super.key, required this.wallpaperId, required this.child});

  @override
  Widget build(BuildContext context) {
    final w = getWallpaper(wallpaperId);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: w.colors,
        ),
      ),
      child: child,
    );
  }
}
