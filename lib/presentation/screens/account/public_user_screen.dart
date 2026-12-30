import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/user.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/core_providers.dart';
import '../../widgets/cdn_image.dart';
import '../../widgets/empty_error_view.dart';
import '../../widgets/gallery_grid.dart';
import '../../widgets/user_role_badges.dart';
import '../gallery_detail_screen.dart';
import '../search_screen.dart';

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
    _future = _fetchProfile();
  }

  Future<UserProfile> _fetchProfile() {
    return ref
        .read(userApiProvider)
        .getUserProfile(widget.userId, widget.slug);
  }

  Future<void> _refresh() async {
    final next = _fetchProfile();
    setState(() => _future = next);
    await next;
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
    final safeSlug = widget.slug.trim().isEmpty ? 'user' : widget.slug.trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.username ?? 'User Profile'),
        actions: [
          IconButton(
            key: const Key('public_user_open_web'),
            icon: const Icon(Icons.open_in_browser),
            tooltip: 'Open on Web',
            onPressed: () {
              launchUrl(
                Uri.parse(
                  '${ApiConstants.baseUrl}/users/${widget.userId}/$safeSlug/',
                ),
                mode: LaunchMode.externalApplication,
              );
            },
          ),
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
            return const _ProfileSkeleton();
          }
          if (snap.hasError) {
            return EmptyErrorView(
              icon: Icons.error_outline,
              title: 'Failed to load profile',
              subtitle: snap.error.toString(),
              onRetry: _refresh,
            );
          }

          final p = snap.data!;
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          final favoriteTags = parseFavoriteTags(p.favoriteTags);
          final favoriteItems =
              p.recentFavorites.map((f) => f.toGalleryListItem()).toList();
          final hasSpecialRole = p.isSuperuser || p.isStaff;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                  sliver: SliverToBoxAdapter(
                    child: Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(2.5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: p.isSuperuser
                                          ? Colors.amberAccent
                                          : p.isStaff
                                              ? Colors.lightBlueAccent
                                              : scheme.outlineVariant,
                                      width: hasSpecialRole ? 2.5 : 1.5,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: SizedBox(
                                      width: 72,
                                      height: 72,
                                      child: CdnImage(
                                        directUrl: p.avatarUrl,
                                        memCacheWidth: 200,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.username,
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      if (p.isSuperuser ||
                                          p.isStaff ||
                                          p.roles.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        UserRoleBadges(
                                          isSuperuser: p.isSuperuser,
                                          isStaff: p.isStaff,
                                          roles: p.roles,
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.calendar_today_outlined,
                                            size: 13,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: Text(
                                              'Joined ${Formatters.formatFullUploadDate(p.dateJoined)}',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _StatPill(
                                  icon: Icons.favorite_outline,
                                  label:
                                      '${p.recentFavorites.length} favorites',
                                  color: scheme.primary,
                                ),
                                _StatPill(
                                  icon: Icons.chat_bubble_outline,
                                  label: '${p.recentComments.length} comments',
                                  color: scheme.secondary,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (p.about.trim().isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'About',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Card(
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: SelectableText(
                                p.about.trim(),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (favoriteTags.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Favorite Tags',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: favoriteTags.map((tag) {
                              return ActionChip(
                                key: ValueKey('favorite_tag_chip_$tag'),
                                avatar: Icon(
                                  Icons.sell_outlined,
                                  size: 15,
                                  color: scheme.primary,
                                ),
                                label: Text(
                                  tag,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => SearchScreen(
                                      initialQuery:
                                          formatFavoriteTagSearchQuery(tag),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 18, 14, 8),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'Recent Favorites (${p.recentFavorites.length})',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                if (favoriteItems.isEmpty)
                  const SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    sliver: SliverToBoxAdapter(
                      child: _EmptySectionCard(
                        icon: Icons.favorite_border,
                        message: 'No public favorites yet',
                      ),
                    ),
                  )
                else
                  SliverGalleryGrid(
                    items: favoriteItems,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 18, 14, 8),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'Recent Comments (${p.recentComments.length})',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                if (p.recentComments.isEmpty)
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(14, 0, 14, 24),
                    sliver: SliverToBoxAdapter(
                      child: _EmptySectionCard(
                        icon: Icons.chat_bubble_outline,
                        message: 'No recent comments yet',
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                    sliver: SliverList.builder(
                      itemCount: p.recentComments.length,
                      itemBuilder: (_, i) {
                        final c = p.recentComments[i];
                        return Card(
                          key: ValueKey('user_comment_card_${c.id}'),
                          margin: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    GalleryDetailScreen(galleryId: c.galleryId),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          c.galleryTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        Formatters.relativeUnixTime(c.postDate),
                                        key: ValueKey(
                                          'user_comment_time_${c.id}',
                                        ),
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    c.body,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      height: 1.35,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.menu_book_outlined,
                                        size: 14,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          'Gallery #${c.galleryId}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right,
                                        size: 18,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySectionCard extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptySectionCard({
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: scheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Text(
              message,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileSkeleton extends StatefulWidget {
  const _ProfileSkeleton();

  @override
  State<_ProfileSkeleton> createState() => _ProfileSkeletonState();
}

class _ProfileSkeletonState extends State<_ProfileSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.35, end: 0.85).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _opacity,
      builder: (context, _) {
        final fill = Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: _opacity.value);
        return ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: fill,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FractionallySizedBox(
                            widthFactor: 0.6,
                            child: Container(
                              height: 18,
                              decoration: BoxDecoration(
                                color: fill,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          FractionallySizedBox(
                            widthFactor: 0.4,
                            child: Container(
                              height: 14,
                              decoration: BoxDecoration(
                                color: fill,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          FractionallySizedBox(
                            widthFactor: 0.75,
                            child: Container(
                              height: 12,
                              decoration: BoxDecoration(
                                color: fill,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              height: 180,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              height: 100,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ],
        );
      },
    );
  }
}
