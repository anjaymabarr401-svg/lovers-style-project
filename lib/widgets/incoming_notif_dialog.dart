import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models.dart';

class IncomingNotifDialog extends StatefulWidget {
  final CustomNotification notification;
  final String fromName;

  const IncomingNotifDialog({
    super.key,
    required this.notification,
    required this.fromName,
  });

  @override
  State<IncomingNotifDialog> createState() => _IncomingNotifDialogState();
}

class _IncomingNotifDialogState extends State<IncomingNotifDialog> {
  @override
  void initState() {
    super.initState();
    _vibrate();
  }

  Future<void> _vibrate() async {
    for (int i = 0; i < 4; i++) {
      await HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 250));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3D0020), Color(0xFF1A0A2E), Color(0xFF000000)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x33FF3D6E),
                    border: Border.all(color: const Color(0xFFFF3D6E), width: 3),
                  ),
                  child: const Icon(
                    Icons.notifications_active,
                    size: 72,
                    color: Color(0xFFFF3D6E),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Pesan dari ${widget.fromName}',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xCC15101E),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0x33FFFFFF)),
                  ),
                  child: Text(
                    widget.notification.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.check),
                    label: const Text('Oke'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
