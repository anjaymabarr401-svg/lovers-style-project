import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models.dart';
import '../services/supabase_service.dart';
import '../widgets/verified_badge.dart';

class EditProfileScreen extends StatefulWidget {
  final AppUser me;
  const EditProfileScreen({super.key, required this.me});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _handleCtrl;
  late TextEditingController _bioCtrl;
  late TextEditingController _linkCtrl;
  late AppUser _me;
  bool _busy = false;
  String? _err;
  File? _pickedAvatar;
  File? _pickedBanner;

  @override
  void initState() {
    super.initState();
    _me = widget.me;
    _nameCtrl = TextEditingController(text: _me.username);
    _handleCtrl = TextEditingController(text: _me.handle ?? '');
    _bioCtrl = TextEditingController(text: _me.bio);
    _linkCtrl = TextEditingController(text: _me.link);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _handleCtrl.dispose();
    _bioCtrl.dispose();
    _linkCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource src, {required bool isBanner}) async {
    final picker = ImagePicker();
    final f = await picker.pickImage(
      source: src,
      maxWidth: isBanner ? 1600 : 512,
      imageQuality: 85,
    );
    if (f == null) return;
    setState(() {
      if (isBanner) {
        _pickedBanner = File(f.path);
      } else {
        _pickedAvatar = File(f.path);
      }
    });
  }

  Future<void> _showPicker({required bool isBanner}) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF15101E),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Ambil dari galeri'),
              onTap: () {
                Navigator.pop(ctx);
                _pick(ImageSource.gallery, isBanner: isBanner);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Ambil dari kamera'),
              onTap: () {
                Navigator.pop(ctx);
                _pick(ImageSource.camera, isBanner: isBanner);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final handle = _handleCtrl.text.trim().toLowerCase();
    final bio = _bioCtrl.text.trim();
    final link = _linkCtrl.text.trim();

    if (name.isEmpty) {
      setState(() => _err = 'Nama tidak boleh kosong');
      return;
    }
    if (handle.isEmpty || handle.length < 3 || handle.length > 20) {
      setState(() => _err = 'Username 3–20 karakter');
      return;
    }
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(handle)) {
      setState(() => _err = 'Username hanya huruf kecil, angka, dan _');
      return;
    }

    setState(() {
      _busy = true;
      _err = null;
    });

    try {
      final taken = await SupabaseService.isHandleTaken(handle, _me.id);
      if (taken) {
        setState(() {
          _busy = false;
          _err = 'Username sudah dipakai orang lain';
        });
        return;
      }

      final isDev = await SupabaseService.isDeveloperHandle(handle);

      String? avatarUrl = _me.avatarUrl;
      if (_pickedAvatar != null) {
        final bytes = await _pickedAvatar!.readAsBytes();
        avatarUrl = await SupabaseService.uploadImage(
          bucket: 'avatars',
          path: '${_me.id}.jpg',
          bytes: bytes,
        );
      }

      String? bannerUrl = _me.bannerUrl;
      if (_pickedBanner != null) {
        final bytes = await _pickedBanner!.readAsBytes();
        bannerUrl = await SupabaseService.uploadImage(
          bucket: 'banners',
          path: '${_me.id}.jpg',
          bytes: bytes,
        );
      }

      await SupabaseService.updateProfile(
        id: _me.id,
        username: name,
        handle: handle,
        bio: bio,
        link: link,
        avatarUrl: avatarUrl,
        bannerUrl: bannerUrl,
        verified: isDev,
        developer: isDev,
      );

      final updated = await SupabaseService.getUser(_me.id);
      if (!mounted) return;
      if (updated != null) {
        Navigator.of(context).pop(updated);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _err = 'Gagal simpan: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDev = _me.isDeveloper || _handleCtrl.text.trim().toLowerCase() == 'hesaslbeww';

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Banner
              GestureDetector(
                onTap: () => _showPicker(isBanner: true),
                child: Container(
                  height: 160,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F1730),
                    borderRadius: BorderRadius.circular(18),
                    image: _pickedBanner != null
                        ? DecorationImage(
                            image: FileImage(_pickedBanner!),
                            fit: BoxFit.cover,
                          )
                        : _me.bannerUrl != null
                            ? DecorationImage(
                                image: NetworkImage(_me.bannerUrl!),
                                fit: BoxFit.cover,
                              )
                            : null,
                  ),
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.image, size: 14, color: Colors.white),
                            SizedBox(width: 4),
                            Text(
                              'Banner',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Avatar
              Center(
                child: GestureDetector(
                  onTap: () => _showPicker(isBanner: false),
                  child: Stack(
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _pickedAvatar != null
                            ? Image.file(_pickedAvatar!, fit: BoxFit.cover)
                            : _me.avatarUrl != null
                                ? Image.network(
                                    _me.avatarUrl!,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    color: const Color(0xFF2A1B3D),
                                    child: Center(
                                      child: Text(
                                        _me.username
                                            .substring(0, 1)
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 40,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFFF3D6E),
                          ),
                          child: const Icon(
                            Icons.edit,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              TextField(
                controller: _nameCtrl,
                maxLength: 30,
                decoration: const InputDecoration(
                  labelText: 'Nama tampilan',
                  hintText: 'hesa forever!',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    '@',
                    style: TextStyle(
                      fontSize: 20,
                      color: Color(0xFFFF3D6E),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: TextField(
                      controller: _handleCtrl,
                      maxLength: 20,
                      decoration: const InputDecoration(
                        hintText: 'username',
                        counterText: '',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              if (isDev)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: const [
                      VerifiedBadge(size: 16),
                      SizedBox(width: 6),
                      Text(
                        'Akun Developer — centang biru otomatis aktif',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF1DA1F2),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: _bioCtrl,
                maxLines: 3,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Bio',
                  hintText: 'Ceritain singkat tentang kamu',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _linkCtrl,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Link (opsional)',
                  hintText: 'tiktok.com/@username',
                ),
              ),

              if (_err != null) ...[
                const SizedBox(height: 12),
                Text(
                  _err!,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(_busy ? 'Menyimpan…' : 'Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
