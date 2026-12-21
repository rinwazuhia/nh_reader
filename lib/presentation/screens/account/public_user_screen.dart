import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/user.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/core_providers.dart';
import '../../widgets/cdn_image.dart';
import '../../widgets/empty_error_view.dart';
import '../gallery_detail_screen.dart';

class PublicUserScreen extends ConsumerStatefulWidget {
  final int userId;
  final String slug;
  final String? username;

  const PublicUserScreen({
    super.key,
    required this.userId,
    required this.slug,
    this.username,
  });

  @override
  ConsumerState<PublicUserScreen> createState() => _PublicUserScreenState();
}

class _PublicUserScreenState extends ConsumerState<PublicUserScreen> {
  late Future<UserProfile> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(userApiProvider).getUserProfile(widget.userId, widget.slug);
  }

  Future<void> _flagUser() async {
    String cat = 'spam';
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Report User'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: cat,
                items: ApiConstants.flagCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setDlg(() => cat = v ?? 'spam'),
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(labelText: 'Reason'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Report'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      try {
        await ref.read(userApiProvider).flagUser(
              userId: widget.userId,
              category: cat,
              reason: reasonCtrl.text.trim(),
            );
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('User reported')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Report failed: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.username ?? 'User Profile'),
        actions: [
          if (auth.isUserToken)
            IconButton(
              icon: const Icon(Icons.flag_outlined),
              onPressed: _flagUser,
              tooltip: 'Report User',
            ),
        ],
      ),
      body: FutureBuilder<UserProfile>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return EmptyErrorView(
              icon: Icons.error_outline,
              title: 'Failed to load profile',
              subtitle: snap.error.toString(),
              onRetry: () => setState(() {
                _future = ref
                    .read(userApiProvider)
                    .getUserProfile(widget.userId, widget.slug);
              }),
            );
          }
          final p = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Row(
                children: [
                  ClipOval(
                    child: SizedBox(
                      width: 64,
                      height: 64,
                      child: CdnImage(directUrl: p.avatarUrl),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.username,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Joined ${Formatters.formatUnixDate(p.dateJoined)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (p.about.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(p.about),
              ],
              if (p.favoriteTags.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Favorite tags: ${p.favoriteTags}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 18),
              Text(
                'Recent Favorites (${p.recentFavorites.length})',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...p.recentFavorites.map(
                (f) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: SizedBox(
                      width: 44,
                      height: 62,
                      child: CdnImage(
                        relativePath: f.thumbnail,
                        isThumb: true,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    title: Text(
                      f.englishTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text('${f.numPages} pages'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => GalleryDetailScreen(galleryId: f.id),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Recent Comments (${p.recentComments.length})',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...p.recentComments.map(
                (c) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      c.galleryTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(c.body),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            GalleryDetailScreen(galleryId: c.galleryId),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
