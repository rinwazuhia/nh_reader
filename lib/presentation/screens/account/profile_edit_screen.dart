import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../data/models/user.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/core_providers.dart';

class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _aboutCtrl;
  late final TextEditingController _favTagsCtrl;
  final _currPwCtrl = TextEditingController();
  final _newPwCtrl = TextEditingController();
  String _theme = 'black';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final me = ref.read(authProvider).user;
    _usernameCtrl = TextEditingController(text: me?.username ?? '');
    _emailCtrl = TextEditingController(text: me?.email ?? '');
    _aboutCtrl = TextEditingController(text: me?.about ?? '');
    _favTagsCtrl = TextEditingController(text: me?.favoriteTags ?? '');
    _theme = me?.theme ?? 'black';
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _aboutCtrl.dispose();
    _favTagsCtrl.dispose();
    _currPwCtrl.dispose();
    _newPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(userApiProvider).updateProfile(
            UpdateProfileRequest(
              username: _usernameCtrl.text.trim(),
              email: _emailCtrl.text.trim().isEmpty
                  ? null
                  : _emailCtrl.text.trim(),
              about: _aboutCtrl.text,
              favoriteTags: _favTagsCtrl.text,
              theme: _theme,
              currentPassword: _currPwCtrl.text,
              newPassword: _newPwCtrl.text,
            ),
          );
      await ref.read(authProvider.notifier).refreshProfile();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Profile updated')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Update failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(userApiProvider).uploadAvatar(file.path);
      await ref.read(authProvider.notifier).refreshProfile();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Avatar uploaded')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Avatar upload failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteAccount() async {
    final pwCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'This permanently deletes your account. Enter your password and type DELETE to confirm.',
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pwCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: confirmCtrl,
              decoration: const InputDecoration(labelText: 'Confirmation (DELETE)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _saving = true);
    try {
      await ref.read(userApiProvider).deleteAccount(
            password: pwCtrl.text,
            confirmation: confirmCtrl.text.trim(),
          );
      await ref.read(authProvider.notifier).logout();
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Delete failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          OutlinedButton.icon(
            onPressed: _saving ? null : _pickAndUploadAvatar,
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text('Upload New Avatar'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _usernameCtrl,
            decoration: const InputDecoration(labelText: 'Username'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _emailCtrl,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _aboutCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'About'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _favTagsCtrl,
            decoration: const InputDecoration(labelText: 'Favorite Tags'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _theme,
            items: const [
              DropdownMenuItem(value: 'black', child: Text('black')),
              DropdownMenuItem(value: 'blue', child: Text('blue')),
              DropdownMenuItem(value: 'light', child: Text('light')),
            ],
            onChanged: (v) => setState(() => _theme = v ?? 'black'),
            decoration: const InputDecoration(labelText: 'Web Theme'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _currPwCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Current Password (only to change password)',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _newPwCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'New Password'),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save Changes'),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _saving ? null : _deleteAccount,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              side: const BorderSide(color: Colors.redAccent),
            ),
            icon: const Icon(Icons.delete_forever_outlined),
            label: const Text('Delete Account'),
          ),
        ],
      ),
    );
  }
}
