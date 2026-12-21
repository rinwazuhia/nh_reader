import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/formatters.dart';
import '../../data/services/offline_download_service.dart';
import '../../providers/auth_providers.dart';
import '../../providers/core_providers.dart';
import '../../providers/gallery_providers.dart';
import '../widgets/cdn_image.dart';
import '../widgets/empty_error_view.dart';
import '../widgets/gallery_grid.dart';
import '../widgets/pagination_bar.dart';
import 'account/auth_screen.dart';
import 'gallery_detail_screen.dart';
import 'reader_screen.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _favSearchCtrl = TextEditingController();
  bool _migratingOffline = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _favSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openRandomFavorite() async {
    try {
      final id =
          await ref.read(favoritesBlacklistApiProvider).getRandomFavoriteId();
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => GalleryDetailScreen(galleryId: id)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Random favorite failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Library'),
        actions: [
          if (auth.isAuthenticated)
            IconButton(
              onPressed: _openRandomFavorite,
              icon: const Icon(Icons.casino_outlined),
              tooltip: 'Random Favorite',
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Favorites'),
            Tab(text: 'Offline'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildFavoritesTab(auth),
          _buildOfflineTab(),
          _buildHistoryTab(),
        ],
      ),
    );
  }

  Widget _buildFavoritesTab(AuthState auth) {
    if (!auth.isAuthenticated) {
      return EmptyErrorView(
        icon: Icons.lock_outline,
        title: 'Sign in to view Favorites',
        subtitle:
            'Connect an API Key or User Token in the Account tab to sync your favorites.',
        retryLabel: 'Sign In',
        onRetry: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
        ),
      );
    }
    final favs = ref.watch(favoritesProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: TextField(
            controller: _favSearchCtrl,
            textInputAction: TextInputAction.search,
            onSubmitted: (q) =>
                ref.read(favoritesProvider.notifier).load(query: q, page: 1),
            decoration: InputDecoration(
              hintText: 'Search inside favorites...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _favSearchCtrl.clear();
                  ref.read(favoritesProvider.notifier).load(query: '', page: 1);
                },
              ),
            ),
          ),
        ),
        Expanded(
          child: favs.isLoading && favs.items.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : favs.error != null && favs.items.isEmpty
                  ? EmptyErrorView(
                      icon: Icons.error_outline,
                      title: 'Failed to load favorites',
                      subtitle: favs.error,
                      onRetry: () => ref
                          .read(favoritesProvider.notifier)
                          .load(page: favs.page),
                    )
                  : favs.items.isEmpty
                      ? const EmptyErrorView(
                          icon: Icons.favorite_border,
                          title: 'No favorites found',
                        )
                      : RefreshIndicator(
                          onRefresh: () => ref
                              .read(favoritesProvider.notifier)
                              .load(page: favs.page),
                          child: GalleryGrid(items: favs.items),
                        ),
        ),
        if (favs.items.isNotEmpty)
          PaginationBar(
            page: favs.page,
            numPages: favs.numPages,
            isLoading: favs.isLoading,
            onPageSelected: (p) =>
                ref.read(favoritesProvider.notifier).load(page: p),
          ),
      ],
    );
  }

  Future<void> _migrateUnmovedOffline(String targetFolder) async {
    if (_migratingOffline) return;
    setState(() => _migratingOffline = true);
    try {
      final moved = await ref
          .read(offlineDownloadsProvider.notifier)
          .migrateAllDownloadsToCurrentRoot(
            onMigratedCover: (id, path) => ref
                .read(readingHistoryProvider.notifier)
                .updateLocalCoverPath(id, path),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Moved $moved offline ${moved == 1 ? 'gallery' : 'galleries'} to $targetFolder',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Move failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _migratingOffline = false);
    }
  }

  Widget _buildOfflineTab() {
    final offline = ref.watch(offlineDownloadsProvider);
    final customDir = ref.watch(
      settingsProvider.select((s) => s.customOfflineDir),
    );
    final activeFolder = OfflineDownloadService.formatDisplayPath(customDir);
    final activeRootPath = ref.watch(activeOfflineRootPathProvider).valueOrNull;

    if (offline.items.isEmpty && offline.active.isEmpty) {
      return EmptyErrorView(
        icon: Icons.download_for_offline_outlined,
        title: 'No offline downloads',
        subtitle:
            'Open any gallery and tap Save Offline to read without internet.\nFiles are saved in $activeFolder.',
      );
    }

    final unmovedItems = offline.items
        .where(
          (g) => OfflineDownloadService.isOutsideActiveFolder(
            g.coverPath,
            customOfflineDir: customDir,
            resolvedActiveRoot: activeRootPath,
          ),
        )
        .toList();
    final unmovedCount = unmovedItems.length;
    final allLegacy = unmovedItems.isNotEmpty &&
        unmovedItems.every(
          (g) => OfflineDownloadService.isLegacyInternalPath(g.coverPath),
        );

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10, left: 4, right: 4),
          child: Row(
            children: [
              Icon(
                Icons.folder_outlined,
                size: 16,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Saved in $activeFolder',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        if (unmovedCount > 0)
          Card(
            key: const Key('offline_migrate_banner'),
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const Icon(Icons.drive_file_move_outline),
              title: Text(
                allLegacy
                    ? '$unmovedCount ${unmovedCount == 1 ? 'gallery is' : 'galleries are'} in private app storage'
                    : '$unmovedCount ${unmovedCount == 1 ? 'gallery is' : 'galleries are'} not in $activeFolder',
              ),
              subtitle: Text(
                allLegacy
                    ? 'Move to $activeFolder to view in file managers.'
                    : 'Still saved in a previous folder. Move to $activeFolder so all offline galleries stay together.',
              ),
              trailing: FilledButton(
                key: const Key('offline_migrate_button'),
                onPressed: _migratingOffline
                    ? null
                    : () => _migrateUnmovedOffline(activeFolder),
                child: _migratingOffline
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Move'),
              ),
            ),
          ),
        ...offline.active.entries.map((entry) {
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text('Downloading Gallery #${entry.key}'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 6),
                  LinearProgressIndicator(value: entry.value.fraction),
                  const SizedBox(height: 4),
                  Text('${entry.value.completed} / ${entry.value.total} pages'),
                ],
              ),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => ref
                    .read(offlineDownloadsProvider.notifier)
                    .cancelDownload(entry.key),
              ),
            ),
          );
        }),
        ...offline.items.map((g) {
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: SizedBox(
                width: 48,
                height: 68,
                child: CdnImage(
                  localFilePath: g.coverPath,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              title: Text(
                g.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${g.pagePaths.length} pages • ${Formatters.formatBytes(g.totalBytes)}',
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReaderScreen(
                    galleryId: g.id,
                    mediaId: g.mediaId,
                    title: g.title,
                    thumbnail: g.thumbnail,
                    localCoverPath: g.coverPath,
                    offlinePagePaths: g.pagePaths,
                  ),
                ),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => ref
                    .read(offlineDownloadsProvider.notifier)
                    .deleteOffline(g.id),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildHistoryTab() {
    final history = ref.watch(readingHistoryProvider);
    final offlineState = ref.watch(offlineDownloadsProvider);
    if (history.isEmpty) {
      return const EmptyErrorView(
        icon: Icons.history,
        title: 'Reading history is empty',
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${history.length} recent galleries'),
              TextButton(
                onPressed: () =>
                    ref.read(readingHistoryProvider.notifier).clear(),
                child: const Text('Clear All'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: history.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final h = history[i];
              final offline = offlineState.find(h.galleryId);
              final localCover = (offline != null && offline.coverPath.isNotEmpty)
                  ? offline.coverPath
                  : h.localCoverPath;
              final remoteThumb = h.thumbnail.isNotEmpty
                  ? h.thumbnail
                  : (offline?.thumbnail ?? '');
              return Card(
                child: ListTile(
                  leading: SizedBox(
                    width: 46,
                    height: 64,
                    child: CdnImage(
                      localFilePath: localCover.isNotEmpty ? localCover : null,
                      relativePath: remoteThumb,
                      isThumb: true,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  title: Text(
                    h.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Page ${h.lastPage} / ${h.numPages} • ${Formatters.relativeUnixTime(h.readAt)}',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GalleryDetailScreen(galleryId: h.galleryId),
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => ref
                        .read(readingHistoryProvider.notifier)
                        .remove(h.galleryId),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
