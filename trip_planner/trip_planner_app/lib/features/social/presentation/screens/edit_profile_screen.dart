import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

/// Instagram-style Edit Profile screen supporting @username, full name, city,
/// bio, and custom avatar URL updates in Supabase `public.profiles`.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _usernameCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _avatarUrlCtrl = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentProfile();
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _bioCtrl.dispose();
    _avatarUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentProfile() async {
    final user = ref.read(currentUserProvider);
    if (user != null) {
      _nameCtrl.text = user.fullName ?? '';
      _cityCtrl.text = user.homeCity ?? '';
      _avatarUrlCtrl.text = user.avatarUrl ?? '';
    }

    try {
      final supabase = Supabase.instance.client;
      final uid = supabase.auth.currentUser?.id ?? user?.id;
      if (uid != null) {
        final row = await supabase
            .from('profiles')
            .select('username, full_name, home_city, bio, avatar_url')
            .eq('id', uid)
            .maybeSingle();
        if (row != null && mounted) {
          _usernameCtrl.text = (row['username'] as String?) ?? '';
          _nameCtrl.text = (row['full_name'] as String?) ?? _nameCtrl.text;
          _cityCtrl.text = (row['home_city'] as String?) ?? _cityCtrl.text;
          _bioCtrl.text = (row['bio'] as String?) ?? '';
          _avatarUrlCtrl.text =
              (row['avatar_url'] as String?) ?? _avatarUrlCtrl.text;
        }
      }
    } catch (_) {}

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _save() async {
    final cleanUsername = _usernameCtrl.text.trim().toLowerCase();
    if (cleanUsername.isNotEmpty &&
        !RegExp(r'^[a-zA-Z0-9._]{3,24}$').hasMatch(cleanUsername)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Username must be 3–24 chars (letters, numbers, . or _).'),
          backgroundColor: AppColors.errorRed,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final supabase = Supabase.instance.client;
      final uid = supabase.auth.currentUser?.id;
      if (uid == null) throw Exception('Please log in first.');

      final avatarUrl = _avatarUrlCtrl.text.trim();
      await supabase.from('profiles').update({
        if (cleanUsername.isNotEmpty) 'username': cleanUsername,
        'full_name': _nameCtrl.text.trim(),
        'home_city': _cityCtrl.text.trim(),
        'bio': _bioCtrl.text.trim(),
        if (avatarUrl.isNotEmpty) 'avatar_url': avatarUrl,
      }).eq('id', uid);

      await ref.read(authControllerProvider.notifier).checkInitialSession();
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated!'),
          backgroundColor: AppColors.satvikGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update profile: $e'),
          backgroundColor: AppColors.errorRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewUrl = _avatarUrlCtrl.text.trim();

    return Scaffold(
      backgroundColor: AppColors.templeStoneSurface,
      appBar: AppBar(
        title: const Text(
          'Edit Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving || _isLoading ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'Save',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.saffronPrimary,
                    ),
                  ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 46,
                      backgroundColor: AppColors.saffronPrimary.withAlpha(28),
                      backgroundImage: previewUrl.isNotEmpty
                          ? NetworkImage(previewUrl)
                          : null,
                      child: previewUrl.isEmpty
                          ? const Icon(
                              Icons.person_rounded,
                              size: 44,
                              color: AppColors.saffronPrimary,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _avatarUrlCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Avatar Photo URL (optional)',
                      hintText: 'https://...',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _usernameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      prefixText: '@',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _cityCtrl,
                    decoration: const InputDecoration(labelText: 'Home City'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _bioCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Bio',
                      hintText:
                          'Share your yatra interests & favorite temples...',
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
