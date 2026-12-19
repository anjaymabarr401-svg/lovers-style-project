import 'package:flutter/material.dart';
import '../models.dart';
import '../theme.dart';

class StatusCard extends StatelessWidget {
  final AppUser? partner;
  final LocationPing? ping;
  final LocationPing? myPing;

  const StatusCard({super.key, required this.partner, this.ping, this.myPing});

  String _activityLabel(String a) {
    switch (a) {
      case 'jalan':
        return 'Jalan kaki';
      case 'motor':
        return 'Naik motor';
      case 'mobil':
        return 'Naik mobil';
      default:
        return 'Diam';
    }
  }

  IconData _activityIcon(String a) {
    switch (a) {
      case 'jalan':
        return Icons.directions_walk;
      case 'motor':
        return Icons.two_wheeler;
      case 'mobil':
        return Icons.directions_car;
      default:
        return Icons.pause_circle_outline;
    }
  }

  String _fmtAgo(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inSeconds < 30) return 'baru saja';
    if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
    if (d.inHours < 24) return '${d.inHours} jam lalu';
    return '${d.inDays} hari lalu';
  }

  @override
  Widget build(BuildContext context) {
    final p = ping;
    final isSpeeding = p != null && p.speedKmh >= 45;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xCC15101E),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF3D6E), Color(0xFFB43CFF)],
                  ),
                  border: Border.all(color: Colors.white24, width: 2),
                ),
                child: Center(
                  child: Text(
                    (partner?.username ?? '?').substring(0, 1).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partner?.username ?? 'Pasangan',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 10,
                          color: p != null
                              ? const Color(0xFF3DDC84)
                              : Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            partner?.status ?? 'Belum diset',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.muted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (p != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          p.charging
                              ? Icons.battery_charging_full
                              : Icons.battery_full,
                          size: 16,
                          color: p.battery <= 15 && !p.charging
                              ? Colors.redAccent
                              : Colors.white70,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${p.battery}%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: p.battery <= 15 && !p.charging
                                ? Colors.redAccent
                                : Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
          if (p != null) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _chip(
                  icon: _activityIcon(p.activity),
                  label: _activityLabel(p.activity),
                  color: isSpeeding ? Colors.redAccent : Colors.white70,
                ),
                _chip(
                  icon: Icons.speed,
                  label: '${p.speedKmh.toStringAsFixed(0)} km/j',
                  color: isSpeeding ? Colors.redAccent : Colors.white70,
                ),
                _chip(
                  icon: Icons.update,
                  label: _fmtAgo(p.timestamp),
                  color: Colors.white70,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1730),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}
