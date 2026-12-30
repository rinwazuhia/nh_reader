import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/api_constants.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/comment.dart';
import '../../data/models/community.dart';
import '../../data/models/gallery.dart';
import '../../data/models/local_models.dart';
import '../../data/models/tag.dart';
import '../../data/services/offline_download_service.dart';
import '../../providers/auth_providers.dart';
import '../../providers/core_providers.dart';
import '../../providers/gallery_providers.dart';
import '../widgets/cdn_image.dart';
import '../widgets/empty_error_view.dart';
import '../widgets/gallery_card.dart';
import '../widgets/tag_chip.dart';
import '../widgets/user_role_badges.dart';
import 'account/public_user_screen.dart';
import 'cover_viewer_screen.dart';
import 'gallery_edit_sheet.dart';
import 'reader_screen.dart';
import 'search_screen.dart';
import 'tag_detail_screen.dart';

class GalleryDetailScreen extends ConsumerStatefulWidget {
  final int galleryId;

  const GalleryDetailScreen({super.key, required this.galleryId});

  @override
  ConsumerState<GalleryDetailScreen> createState() =>
      _GalleryDetailScreenState();
}

class _GalleryDetailScreenState extends ConsumerState<GalleryDetailScreen> {
  final _commentCtrl = TextEditingController();
  bool _togglingFav = false;
  bool _postingComment = false;
  bool? _localFavorited;
  int? _localFavCount;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleFavorite(GalleryDetail g) async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in via Account tab to favorite')),
      );
      return;
    }
    setState(() => _togglingFav = true);
    final current = _localFavorited ?? g.isFavorited ?? false;
    try {
      final api = ref.read(galleryApiProvider);
      final resp = current
          ? await api.removeFavorite(g.id)
          : await api.addFavorite(g.id);
      if (mounted) {
        setState(() {
          _localFavorited = resp.favorited;
          if (resp.numFavorites != null) _localFavCount = resp.numFavorites;
        });
      }
      ref.invalidate(favoritesProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Favorite failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _togglingFav = false);
    }
  }

  Future<void> _startOfflineDownload(GalleryDetail g) async {
    final settings = ref.read(settingsProvider);
    try {
      await ref.read(offlineDownloadsProvider.notifier).startDownload(
            g,
            preferredThumbIndex: settings.preferredThumbServerIndex,
            preferredImageIndex: settings.preferredImageServerIndex,
          );
      if (mounted) {
        final folderLabel = OfflineDownloadService.formatDisplayPath(
          settings.customOfflineDir,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved offline to $folderLabel/${g.id}'),
          ),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        final msg = CancelToken.isCancel(e)
            ? 'Download cancelled'
            : 'Download failed: ${e.message ?? e.toString()}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    } catch (e) {
      if (mounted) {
        final clean = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Download failed: $clean')));
      }
    }
  }

  Future<void> _requestArchiveUrl(GalleryDetail g) async {
    final format = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Archive Download Format'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'zip'),
            child: const Text('ZIP Archive'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'cbz'),
            child: const Text('CBZ Comic Archive'),
          ),
        ],
      ),
    );
    if (format == null) return;
    try {
      final resp = await ref
          .read(galleryApiProvider)
          .getDownloadUrl(g.id, format: format);
      final uri = Uri.tryParse(resp.url);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Archive URL error: $e')));
      }
    }
  }

  Future<void> _postComment(GalleryDetail g) async {
    final body = _commentCtrl.text.trim();
    if (body.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Comment must be at least 10 characters')),
      );
      return;
    }
    setState(() => _postingComment = true);
    try {
      await ref.read(commentApiProvider).createComment(
            galleryId: g.id,
            body: body,
          );
      _commentCtrl.clear();
      ref.invalidate(galleryDetailProvider(widget.galleryId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Comment failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _postingComment = false);
    }
  }

  Future<void> _flagComment(CommentModel comment) async {
    String selectedCat = 'spam';
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Report Comment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedCat,
                items: ApiConstants.flagCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setDlgState(() => selectedCat = v ?? 'spam'),
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Reason (optional)'),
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
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      try {
        await ref.read(commentApiProvider).flagComment(
              commentId: comment.id,
              category: selectedCat,
              reason: reasonCtrl.text.trim(),
            );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Comment reported')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Report failed: $e')));
        }
      }
    }
  }

  void _openCoverPreview(GalleryDetail g, OfflineGallery? offline) {
    final coverPath =
        g.cover.path.isNotEmpty ? g.cover.path : g.thumbnail.path;
    final fallbackLocal =
        (coverPath.isEmpty && offline != null && offline.coverPath.isNotEmpty)
            ? offline.coverPath
            : null;
    final title = g.title.english.isNotEmpty ? g.title.english : g.title.pretty;
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, _, _) => CoverViewerScreen(
          heroTag: 'gallery-cover-${g.id}',
          title: title,
          relativePath: coverPath,
          localFilePath: fallbackLocal,
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: child,
        ),
      ),
    );
  }

  void _openReader(GalleryDetail g, int startPageIndex, OfflineGallery? offline) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          galleryId: g.id,
          mediaId: g.mediaId,
          title: g.title.pretty.isNotEmpty ? g.title.pretty : g.title.english,
          thumbnail: g.thumbnail.path,
          localCoverPath: offline?.coverPath,
          onlinePages: offline == null ? g.pages : null,
          offlinePagePaths: offline?.pagePaths,
          initialPage: startPageIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncDetail = ref.watch(galleryDetailProvider(widget.galleryId));
    final auth = ref.watch(authProvider);
    final offlineState = ref.watch(offlineDownloadsProvider);
    final history = ref.watch(readingHistoryProvider);

    ReadingHistoryItem? historyItem;
    for (final h in history) {
      if (h.galleryId == widget.galleryId) {
        historyItem = h;
        break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('#${widget.galleryId}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy),
            tooltip: 'Copy Gallery ID',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: '${widget.galleryId}'));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Copied #${widget.galleryId}')),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.open_in_browser),
            tooltip: 'Open on Web',
            onPressed: () {
              launchUrl(
                Uri.parse('${ApiConstants.baseUrl}/g/${widget.galleryId}/'),
                mode: LaunchMode.externalApplication,
              );
            },
          ),
        ],
      ),
      body: asyncDetail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyErrorView(
          icon: Icons.error_outline,
          title: 'Failed to load gallery #${widget.galleryId}',
          subtitle: e.toString(),
          onRetry: () =>
              ref.invalidate(galleryDetailProvider(widget.galleryId)),
        ),
        data: (g) {
          final isFav = _localFavorited ?? g.isFavorited ?? false;
          final favCount = _localFavCount ?? g.numFavorites;
          final offline = offlineState.find(g.id);
          final progress = offlineState.active[g.id];

          final Map<String, List<TagModel>> groupedTags = {};
          for (final t in g.tags) {
            groupedTags.putIfAbsent(t.type, () => []).add(t);
          }

          return RefreshIndicator(
            onRefresh: () async {
              _localFavorited = null;
              _localFavCount = null;
              ref.invalidate(galleryDetailProvider(widget.galleryId));
            },
            child: CustomScrollView(
              cacheExtent: 500,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GestureDetector(
                              key: const Key('gallery_detail_cover'),
                              onTap: () => _openCoverPreview(g, offline),
                              child: Hero(
                                tag: 'gallery-cover-${g.id}',
                                child: SizedBox(
                                  width: 130,
                                  height: 185,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      CdnImage(
                                        relativePath: g.cover.path,
                                        isThumb: true,
                                        memCacheWidth: 420,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      Positioned(
                                        right: 6,
                                        bottom: 6,
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: Colors.black
                                                .withValues(alpha: 0.65),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: const Icon(
                                            Icons.zoom_in,
                                            size: 16,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    g.title.english,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  if ((g.title.japanese ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      g.title.japanese!,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                                .withValues(alpha: 0.7),
                                          ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 6,
                                    children: [
                                      _MetaPill(
                                        Icons.menu_book,
                                        '${g.numPages} pages',
                                      ),
                                      _MetaPill(
                                        Icons.favorite,
                                        Formatters.compactNumber(favCount),
                                      ),
                                      _MetaPill(
                                        Icons.calendar_today,
                                        Formatters.formatFullUploadDate(
                                          g.uploadDate,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (g.scanlator.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      'Scanlator: ${g.scanlator}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                key: const Key('gallery_detail_read_button'),
                                onPressed: g.pages.isEmpty && offline == null
                                    ? null
                                    : () {
                                        final pageCount = offline != null
                                            ? offline.pagePaths.length
                                            : g.pages.length;
                                        final startIdx = historyItem != null &&
                                                pageCount > 0
                                            ? (historyItem.lastPage - 1)
                                                .clamp(0, pageCount - 1)
                                            : 0;
                                        _openReader(g, startIdx, offline);
                                      },
                                icon: const Icon(Icons.chrome_reader_mode),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    historyItem != null
                                        ? 'Continue • Page ${historyItem.lastPage}'
                                        : 'Read',
                                    maxLines: 1,
                                    softWrap: false,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              onPressed:
                                  _togglingFav ? null : () => _toggleFavorite(g),
                              icon: Icon(
                                isFav ? Icons.favorite : Icons.favorite_border,
                                color: isFav
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                              ),
                              tooltip:
                                  isFav ? 'Remove Favorite' : 'Add Favorite',
                            ),
                            const SizedBox(width: 4),
                            IconButton.filledTonal(
                              onPressed: progress != null
                                  ? () => ref
                                      .read(offlineDownloadsProvider.notifier)
                                      .cancelDownload(g.id)
                                  : offline != null
                                      ? () => ref
                                          .read(
                                              offlineDownloadsProvider.notifier)
                                          .deleteOffline(g.id)
                                      : () => _startOfflineDownload(g),
                              icon: Icon(
                                progress != null
                                    ? Icons.close
                                    : offline != null
                                        ? Icons.download_done
                                        : Icons.download_for_offline_outlined,
                              ),
                              tooltip: offline != null
                                  ? 'Delete Offline Copy'
                                  : 'Save Offline',
                            ),
                            const SizedBox(width: 4),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert),
                              onSelected: (action) {
                                if (action == 'archive') {
                                  _requestArchiveUrl(g);
                                } else if (action == 'edit') {
                                  if (!auth.isUserToken) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Gallery editing requires a User Token login',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    showDragHandle: true,
                                    builder: (_) => GalleryEditSheet(gallery: g),
                                  ).then((updated) {
                                    if (updated == true) {
                                      ref.invalidate(
                                        galleryDetailProvider(widget.galleryId),
                                      );
                                    }
                                  });
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'archive',
                                  child: Text('Download ZIP / CBZ'),
                                ),
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Submit Tag Edit'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (progress != null) ...[
                          const SizedBox(height: 10),
                          LinearProgressIndicator(value: progress.fraction),
                          const SizedBox(height: 4),
                          Text(
                            'Downloading offline: ${progress.completed} / ${progress.total} pages',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 16),
                        for (final type in ApiConstants.tagTypes)
                          if ((groupedTags[type] ?? const []).isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(
                                type[0].toUpperCase() + type.substring(1),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: groupedTags[type]!.map((tag) {
                                return TagChip(
                                  tag: tag,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => TagDetailScreen(
                                        tagId: tag.id,
                                        tagType: tag.type,
                                        tagSlug: tag.slug,
                                        initialName: tag.name,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                          ],
                        if (g.numPages > 0) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              'Pages',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: InkWell(
                              key: const Key('gallery_detail_pages_filter_chip'),
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => SearchScreen(
                                    initialQuery: 'pages:${g.numPages}',
                                  ),
                                ),
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.cyanAccent
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Text(
                                  '${g.numPages}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (g.suggestions != null &&
                            (g.suggestions!.trending.isNotEmpty ||
                                g.suggestions!.active.isNotEmpty ||
                                g.suggestions!.mine.isNotEmpty))
                          _SuggestionsSection(
                            galleryId: g.id,
                            bundle: g.suggestions!,
                            onChanged: () => ref.invalidate(
                              galleryDetailProvider(widget.galleryId),
                            ),
                          ),
                        if (g.pages.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Pages (${g.pages.length})',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                ),
                if (g.pages.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    sliver: SliverGrid.builder(
                      addAutomaticKeepAlives: false,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        childAspectRatio: 0.7,
                        crossAxisSpacing: 6,
                        mainAxisSpacing: 6,
                      ),
                      itemCount: g.pages.length,
                      itemBuilder: (_, idx) {
                        final page = g.pages[idx];
                        return RepaintBoundary(
                          child: InkWell(
                            onTap: () => _openReader(g, idx, offline),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CdnImage(
                                  relativePath: page.thumbnail,
                                  isThumb: true,
                                  memCacheWidth: 260,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                Positioned(
                                  bottom: 4,
                                  right: 4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.7),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      '${page.number}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 18, 14, 8),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if ((g.related ?? const []).isNotEmpty) ...[
                          Text(
                            'Related Galleries',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 230,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              cacheExtent: 300,
                              addAutomaticKeepAlives: false,
                              itemCount: g.related!.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (_, i) => SizedBox(
                                width: 140,
                                child: GalleryCard(gallery: g.related![i]),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                        Text(
                          'Comments (${g.commentCount ?? g.comments?.length ?? 0})',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        if (auth.isUserToken)
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _commentCtrl,
                                  minLines: 1,
                                  maxLines: 3,
                                  decoration: const InputDecoration(
                                    hintText: 'Write a comment (min 10 chars)...',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                onPressed: _postingComment
                                    ? null
                                    : () => _postComment(g),
                                icon: _postingComment
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.send),
                              ),
                            ],
                          )
                        else
                          Text(
                            'Sign in with a User Token to post or flag comments.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        const SizedBox(height: 10),
                        if ((g.comments ?? const []).isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text('No comments yet.'),
                          ),
                      ],
                    ),
                  ),
                ),
                if ((g.comments ?? const []).isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                    sliver: SliverList.builder(
                      itemCount: g.comments!.length,
                      itemBuilder: (_, i) {
                        final c = g.comments![i];
                        final isOwn = auth.user?.id == c.poster.id;
                        void openPosterProfile() {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PublicUserScreen(
                                userId: c.poster.id,
                                slug: c.poster.slug,
                                username: c.poster.username,
                              ),
                            ),
                          );
                        }
                        return Card(
                          key: ValueKey('gallery_comment_card_${c.id}'),
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    GestureDetector(
                                      key: ValueKey('comment_avatar_${c.id}'),
                                      onTap: openPosterProfile,
                                      child: ClipOval(
                                        child: SizedBox(
                                          width: 36,
                                          height: 36,
                                          child: CdnImage(
                                            directUrl: c.poster.avatarUrl,
                                            width: 36,
                                            height: 36,
                                            memCacheWidth: 120,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              GestureDetector(
                                                key: ValueKey(
                                                  'comment_username_${c.id}',
                                                ),
                                                onTap: openPosterProfile,
                                                child: Text(
                                                  c.poster.username,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 13.5,
                                                  ),
                                                ),
                                              ),
                                              if (c.poster.isSuperuser ||
                                                  c.poster.isStaff ||
                                                  c.poster.roles.isNotEmpty)
                                                UserRoleBadges(
                                                  isSuperuser:
                                                      c.poster.isSuperuser,
                                                  isStaff: c.poster.isStaff,
                                                  roles: c.poster.roles,
                                                  compact: true,
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            Formatters.relativeUnixTime(
                                              c.postDate,
                                            ),
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (auth.isUserToken)
                                      PopupMenuButton<String>(
                                        onSelected: (val) async {
                                          if (val == 'flag') {
                                            await _flagComment(c);
                                          } else if (val == 'delete') {
                                            await ref
                                                .read(commentApiProvider)
                                                .deleteComment(c.id);
                                            ref.invalidate(
                                              galleryDetailProvider(
                                                widget.galleryId,
                                              ),
                                            );
                                          }
                                        },
                                        itemBuilder: (_) => [
                                          if (isOwn)
                                            const PopupMenuItem(
                                              value: 'delete',
                                              child: Text('Delete'),
                                            ),
                                          const PopupMenuItem(
                                            value: 'flag',
                                            child: Text('Report'),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text(
                                    c.body,
                                    key: ValueKey('comment_body_${c.id}'),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(height: 1.38),
                                  ),
                                ),
                              ],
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

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MetaPill(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13),
          const SizedBox(width: 4),
          Flexible(
            child: Text(text, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _SuggestionsSection extends ConsumerWidget {
  final int galleryId;
  final GallerySuggestionsBundle bundle;
  final VoidCallback onChanged;

  const _SuggestionsSection({
    required this.galleryId,
    required this.bundle,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = [...bundle.trending, ...bundle.active];
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Community Tag Suggestions (${bundle.counts.trending + bundle.counts.active})',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...all.take(6).map((s) {
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${s.action.toUpperCase()}: ${s.tag.type}:${s.tag.name}'),
                subtitle: Text('Score: ${s.score ?? 0} • Voters: ${s.voterCount}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.thumb_up_outlined,
                        size: 18,
                        color: s.myVote == 1
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                      onPressed: () async {
                        try {
                          await ref.read(communityApiProvider).voteOnSuggestion(
                                galleryId: galleryId,
                                suggestionId: s.id,
                                vote: s.myVote == 1 ? 0 : 1,
                              );
                          onChanged();
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Vote failed: $e')),
                            );
                          }
                        }
                      },
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.thumb_down_outlined,
                        size: 18,
                        color: s.myVote == -1 ? Colors.redAccent : null,
                      ),
                      onPressed: () async {
                        try {
                          await ref.read(communityApiProvider).voteOnSuggestion(
                                galleryId: galleryId,
                                suggestionId: s.id,
                                vote: s.myVote == -1 ? 0 : -1,
                              );
                          onChanged();
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Vote failed: $e')),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
