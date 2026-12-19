import 'package:flutter/material.dart';
import '../models.dart';
import 'threads_feed.dart';
import 'partner_tab.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  final AppUser me;
  const HomeShell({super.key, required this.me});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late AppUser _me;

  @override
  void initState() {
    super.initState();
    _me = widget.me;
  }

  void _refreshMe(AppUser u) => setState(() => _me = u);

  @override
  Widget build(BuildContext context) {
    final pages = [
      ThreadsFeed(me: _me),
      PartnerTab(me: _me),
      ProfileTikTokScreen(me: _me, onUserUpdated: _refreshMe),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: const Color(0xFF0F0A18),
        indicatorColor: const Color(0x33FF3D6E),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: Color(0xFFFF3D6E)),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite, color: Color(0xFFFF3D6E)),
            label: 'Partner',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: Color(0xFFFF3D6E)),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
