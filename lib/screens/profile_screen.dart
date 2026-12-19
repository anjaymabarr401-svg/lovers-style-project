import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';
import '../services/supabase_service.dart';
import '../services/location_service.dart';
import '../services/settings_service.dart';
import '../widgets/gradient_bg.dart';
import '../widgets/verified_badge.dart';
import 'edit_profile_screen.dart';
import 'account_screen.dart';
import 'settings_screen.dart';
import 'wallpaper_screen.dart';

class ProfileTikTokScreen extends StatefulWidget {
  final AppUser me;
  final ValueChanged<AppUser> onUserUpdated;
  const ProfileTikTokScreen({
    super.key,
    required this.me,
    required this.onUserUpdated,
  });

  @override
  State<ProfileTikTokScreen> createState() => _ProfileTikTokScreenState();
}

class _ProfileTikTokScreenState extends State<ProfileTikTokScreen> {
  late AppUser _me;
  StreamSubscription<AppUser>? _meSub;
  StreamSubscription<List<Map<String, dynamic>>>? _postsSub;
  List<Map<String, dynamic>> _myPosts = [];
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _me = widget.me;
    _watchMe();
    _watchPosts();
  }

  void _watchMe() {
    _meSub?.cancel();
    _meSub = SupabaseService.watchUser(_me.id).listen((u) {
      if (!mounted) return;
      setState(() => _me = u);
      widget.onUserUpdated(u);
    }, onError: (_) {});
  }

  void _watchPosts() {
    _postsSub?.cancel();
    _postsSub = Supabase.instance.client
        .from('posts')
        .stream(primaryKey: ['id'])
        .eq('author_id', _me.id)
        .order('created_at')
        .listen((rows) {
      if (!mounted) return;
      setState(() => _myPosts = rows.reversed.toList());
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _meSub?.cancel();
    _postsSub?.cancel();
    super.dispose();
  }

  Future<void> _editProfile() async {
    final result = await Navigator.of(context).push<AppUser>(
      MaterialPageRoute(builder: (_) => EditProfileScreen(me: _me)),
    );
    if (result != null && mounted) {
      setState(() => _me = result);
      widget.onUserUpdated(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBg(
        wallpaperId: _me.wallpaper,
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              final me = await SupabaseService.getUser(_me.id);
              if (mounted && me != null) {
                setState(() => _me = me);
                widget.onUserUpdated(me);
              }
            },
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _header()),
                SliverToBoxAdapter(child: _statsAndBio()),
                SliverToBoxAdapter(child: _actionRow()),
                SliverToBoxAdapter(child: _tabs()),
                if (_selectedTab == 0)
                  _postsSliver()
                else
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Belum ada konten suka.',
                          style: TextStyle(color: Colors.white54),
                        ),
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

  Widget _header() {
    return SizedBox(
      height: 240,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Banner
          Positioned.fill(
            child: _me.bannerUrl != null
                ? Image.network(
                    _me.bannerUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _bannerFallback(),
                  )
                : _bannerFallback(),
          ),
          // Gradient bawah biar avatar kebaca
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.7),
                  ],
                ),
              ),
            ),
          ),
          // Tombol kanan atas
          Positioned(
            top: 8,
            right: 8,
            child: Row(
              children: [
                _iconBtn(Icons.settings_outlined, () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SettingsScreen(me: _me),
                    ),
                  );
                }),
                const SizedBox(width: 8),
                _iconBtn(Icons.wallpaper_outlined, () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => WallpaperScreen(me: _me),
                    ),
                  );
                  final me = await SupabaseService.getUser(_me.id);
                  if (mounted && me != null) {
                    setState(() => _me = me);
                    widget.onUserUpdated(me);
                  }
                }),
                const SizedBox(width: 8),
                _iconBtn(Icons.logout_outlined, () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AccountScreen(me: _me),
                    ),
                  );
                }),
              ],
            ),
          ),
          // Avatar + nama
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: _editProfile,
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.5),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _me.avatarUrl != null
                        ? Image.network(
                            _me.avatarUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _avatarFallback(),
                          )
                        : _avatarFallback(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _me.username,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_me.isVerified) ...[
                            const SizedBox(width: 6),
                            const VerifiedBadge(size: 20),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '@${_me.handle ?? _me.id.substring(0, 6)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bannerFallback() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFF3D6E), Color(0xFFB43CFF)],
          ),
        ),
      );

  Widget _avatarFallback() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFF3D6E), Color(0xFFB43CFF)],
          ),
        ),
        child: Center(
          child: Text(
            _me.username.substring(0, 1).toUpperCase(),
            style: const TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      );

  Widget _iconBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: const Color(0x88000000),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      ),
    );
  }

  Widget _statsAndBio() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _statItem('${_me.following}', 'Mengikuti'),
              const SizedBox(width: 24),
              _statItem('${_me.followers}', 'Pengikut'),
              const SizedBox(width: 24),
              _statItem('${_me.likesTotal}', 'Suka'),
            ],
          ),
          const SizedBox(height: 14),
          if (_me.bio.isNotEmpty)
            Text(
              _me.bio,
              style: const TextStyle(fontSize: 14, height: 1.35),
            ),
          if (_me.link.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.link, size: 14, color: Color(0xFF5C9CFF)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _me.link,
                    style: const TextStyle(
                      color: Color(0xFF5C9CFF),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statItem(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.white60)),
      ],
    );
  }

  Widget _actionRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: _editProfile,
              icon: const Icon(Icons.edit, size: 16),
              label: const Text('Edit Profile'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SettingsScreen(me: _me),
                  ),
                );
              },
              icon: const Icon(Icons.settings, size: 16),
              label: const Text('Settings'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: _tabBtn(Icons.grid_view, 'Postingan', 0),
          ),
          Expanded(
            child: _tabBtn(Icons.favorite_border, 'Suka', 1),
          ),
        ],
      ),
    );
  }

  Widget _tabBtn(IconData icon, String label, int index) {
    final active = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? const Color(0xFFFF3D6E) : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: active ? const Color(0xFFFF3D6E) : Colors.white60,
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? const Color(0xFFFF3D6E) : Colors.white60,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _postsSliver() {
    if (_myPosts.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Belum ada postingan.\nMulai dari tab Home.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54),
            ),
          ),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (_, i) {
            final p = _myPosts[i];
            final likes = (p['likes'] as num?)?.toInt() ?? 0;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0x9915101E),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0x33FFFFFF)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p['content']?.toString() ?? '',
                    style: const TextStyle(fontSize: 14, height: 1.35),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.favorite_border,
                        size: 14,
                        color: Colors.white60,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$likes',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white60,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
          childCount: _myPosts.length,
        ),
      ),
    );
  }
}
