import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';
import '../services/settings_service.dart';
import '../widgets/glass_card.dart';

class ThreadsFeed extends StatefulWidget {
  final AppUser me;
  const ThreadsFeed({super.key, required this.me});

  @override
  State<ThreadsFeed> createState() => _ThreadsFeedState();
}

class _ThreadsFeedState extends State<ThreadsFeed> {
  final _ctrl = TextEditingController();
  StreamSubscription<List<Map<String, dynamic>>>? _sub;
  List<Map<String, dynamic>> _posts = [];
  bool _loading = true;
  bool _posting = false;
  bool _isPrivate = true;

  @override
  void initState() {
    super.initState();
    _loadPrivate();
    _sub = Supabase.instance.client
        .from('posts')
        .stream(primaryKey: ['id'])
        .order('created_at')
        .listen((rows) {
      if (!mounted) return;
      setState(() {
        _posts = rows.reversed.toList();
        _loading = false;
      });
    }, onError: (_) {
      if (mounted) setState(() => _loading = false);
    });
  }

  Future<void> _loadPrivate() async {
    final s = await SettingsService.load(widget.me.id);
    if (mounted) setState(() => _isPrivate = s.isPrivate);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _posting = true);
    try {
      await Supabase.instance.client.from('posts').insert({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'author_id': widget.me.id,
        'content': text,
        'is_anon': _isPrivate,
      });
      _ctrl.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal posting: $e')),
      );
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _like(String postId, int likes) async {
    await Supabase.instance.client
        .from('posts')
        .update({'likes': likes + 1}).eq('id', postId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: ShaderMask(
          shaderCallback: (rect) => const LinearGradient(
            colors: [Color(0xFFFF3D6E), Color(0xFFB43CFF)],
          ).createShader(rect),
          child: const Text(
            'Threads',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 22,
              color: Colors.white,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    TextField(
                      controller: _ctrl,
                      maxLines: 3,
                      minLines: 1,
                      decoration: const InputDecoration(
                        hintText: 'Apa yang kamu pikirkan?',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          _isPrivate ? Icons.visibility_off : Icons.public,
                          size: 16,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _isPrivate
                                ? 'Posting sebagai Anonim'
                                : 'Posting dengan nama @${widget.me.handle ?? widget.me.username}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white60,
                            ),
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: _posting ? null : _post,
                          icon: const Icon(Icons.send, size: 16),
                          label: Text(_posting ? '...' : 'Post'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _posts.isEmpty
                      ? const Center(
                          child: Text(
                            'Belum ada postingan. Mulai duluan!',
                            style: TextStyle(color: Colors.white54),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                          itemCount: _posts.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final p = _posts[i];
                            final isAnon = p['is_anon'] == true;
                            final likes = (p['likes'] as num?)?.toInt() ?? 0;
                            return GlassCard(
                              padding: const EdgeInsets.all(14),
                              radius: 22,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 18,
                                        backgroundColor:
                                            const Color(0xFF2A1B3D),
                                        child: Icon(
                                          isAnon
                                              ? Icons.visibility_off
                                              : Icons.person,
                                          size: 18,
                                          color: Colors.white70,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        isAnon ? 'Anonim' : 'Member',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    p['content']?.toString() ?? '',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      height: 1.35,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.favorite_border,
                                          size: 18,
                                        ),
                                        onPressed: () =>
                                            _like(p['id'].toString(), likes),
                                      ),
                                      Text('$likes'),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
