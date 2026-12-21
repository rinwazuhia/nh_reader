import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/models/cdn_config.dart';
import '../../providers/core_providers.dart';
import '../../providers/gallery_providers.dart';
import '../widgets/empty_error_view.dart';
import '../widgets/gallery_card.dart';
import '../widgets/gallery_grid.dart';
import '../widgets/gallery_skeleton.dart';
import '../widgets/pagination_bar.dart';
import 'gallery_detail_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _announcementDismissed = false;
  bool _loadingRandom = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
    ref.read(latestGalleriesProvider.notifier).loadPage(page);
  }

  Future<void> _openRandom() async {
    if (_loadingRandom) return;
    setState(() => _loadingRandom = true);
    try {
      final id = await ref.read(galleryApiProvider).getRandomGalleryId();
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => GalleryDetailScreen(galleryId: id)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load random gallery: $e')),
      );
    } finally {
      if (mounted) setState(() => _loadingRandom = false);
    }
  }

  Future<void> _jumpById() async {
    final ctrl = TextEditingController();
    final id = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Open Gallery by ID'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. 704533'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(ctrl.text.trim());
              if (parsed != null && parsed > 0) {
                Navigator.pop(ctx, parsed);
              }
            },
            child: const Text('Open'),
          ),
        ],
      ),
    );
    if (id != null && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => GalleryDetailScreen(galleryId: id)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appConfig = ref.watch(appConfigProvider);
    final popular = ref.watch(popularGalleriesProvider);
    final latest = ref.watch(latestGalleriesProvider);
    final announcement = appConfig.valueOrNull?.announcement;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'NH Reader',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _jumpById,
            icon: const Icon(Icons.tag),
            tooltip: 'Open Gallery ID',
          ),
          IconButton(
            onPressed: _loadingRandom ? null : _openRandom,
            icon: _loadingRandom
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.casino_outlined),
            tooltip: 'Random Gallery',
          ),
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(popularGalleriesProvider);
                await ref
                    .read(latestGalleriesProvider.notifier)
                    .loadPage(latest.page);
              },
              child: CustomScrollView(
                controller: _scrollController,
                cacheExtent: 600,
                slivers: [
                  if (announcement != null && !_announcementDismissed)
                    SliverToBoxAdapter(
                      child: _AnnouncementBanner(
                        announcement: announcement,
                        onDismiss: () =>
                            setState(() => _announcementDismissed = true),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                      child: Row(
                        children: [
                          Icon(
                            Icons.local_fire_department,
                            color: Theme.of(context).colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Popular Today',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 235,
                      child: popular.when(
                        data: (items) {
                          if (items.isEmpty) {
                            return const Center(child: Text('No popular items'));
                          }
                          return ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            scrollDirection: Axis.horizontal,
                            cacheExtent: 300,
                            addAutomaticKeepAlives: false,
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (_, i) => SizedBox(
                              width: 145,
                              child: GalleryCard(gallery: items[i]),
                            ),
                          );
                        },
                        loading: () => const Center(
                          child: CircularProgressIndicator(),
                        ),
                        error: (err, _) => Center(
                          child: TextButton.icon(
                            onPressed: () =>
                                ref.invalidate(popularGalleriesProvider),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Reload popular'),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 16, 14, 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Latest Uploads',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (latest.total != null)
                            Text(
                              '${latest.total} total',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (latest.isLoading)
                    const SliverGallerySkeletonGrid(itemCount: 8)
                  else if (latest.error != null)
                    SliverFillRemaining(
                      child: EmptyErrorView(
                        icon: Icons.cloud_off_outlined,
                        title: 'Failed to load galleries',
                        subtitle: latest.error,
                        onRetry: () => ref
                            .read(latestGalleriesProvider.notifier)
                            .loadPage(latest.page),
                      ),
                    )
                  else
                    SliverGalleryGrid(items: latest.items),
                ],
              ),
            ),
          ),
          PaginationBar(
            page: latest.page,
            numPages: latest.numPages,
            isLoading: latest.isLoading,
            onPageSelected: _goToPage,
          ),
        ],
      ),
    );
  }
}

class _AnnouncementBanner extends StatelessWidget {
  final Announcement announcement;
  final VoidCallback onDismiss;

  const _AnnouncementBanner({
    required this.announcement,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.campaign_outlined, color: scheme.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  announcement.message,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (announcement.links.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: announcement.links.map((link) {
                      return ActionChip(
                        label: Text(link.text),
                        onPressed: () {
                          final uri = Uri.tryParse(link.url);
                          if (uri != null) launchUrl(uri);
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
