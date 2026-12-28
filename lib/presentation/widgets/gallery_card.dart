import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/gallery_language.dart';
import '../../data/models/gallery.dart';
import '../../data/models/local_models.dart';
import '../../providers/core_providers.dart';
import '../../providers/gallery_providers.dart';
import '../screens/gallery_detail_screen.dart';
import 'cdn_image.dart';

class GalleryCard extends ConsumerWidget {
  final GalleryListItem gallery;
  final bool forceReveal;

  const GalleryCard({
    super.key,
    required this.gallery,
    this.forceReveal = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final behavior = ref.watch(
      settingsProvider.select((s) => s.blacklistedBehavior),
    );
    final preferredTitle = ref.watch(
      settingsProvider.select((s) => s.preferredTitle),
    );
    final isOffline = ref.watch(
      offlineDownloadsProvider.select(
        (s) => s.items.any((item) => item.id == gallery.id),
      ),
    );
    final historyProgress = ref.watch(
      readingHistoryProvider.select((list) {
        for (final item in list) {
          if (item.galleryId == gallery.id) {
            return (lastPage: item.lastPage, numPages: item.numPages);
          }
        }
        return null;
      }),
    );

    final isBlurred = gallery.blacklisted &&
        !forceReveal &&
        behavior == BlacklistedBehavior.blur;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final language = detectGalleryLanguage(gallery.tagIds);
    final totalPages = (historyProgress != null && historyProgress.numPages > 0)
        ? historyProgress.numPages
        : gallery.numPages;
    final hasProgress = historyProgress != null && historyProgress.lastPage > 0;
    final progressFraction = (hasProgress && totalPages > 0)
        ? (historyProgress.lastPage / totalPages).clamp(0.0, 1.0)
        : 0.0;
    final isCompleted =
        hasProgress && totalPages > 0 && historyProgress.lastPage >= totalPages;
    final bottomOverlayOffset = hasProgress ? 8.0 : 6.0;
    final suggestion = gallery.suggestion;

    return RepaintBoundary(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => GalleryDetailScreen(galleryId: gallery.id),
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CdnImage(
                      relativePath: gallery.thumbnail,
                      isThumb: true,
                      memCacheWidth: 420,
                      fit: BoxFit.cover,
                    ),
                    if (isBlurred)
                      Positioned.fill(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                          child: Container(
                            color: Colors.black.withValues(alpha: 0.45),
                            alignment: Alignment.center,
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.visibility_off, color: Colors.white),
                                SizedBox(height: 4),
                                Text(
                                  'Blacklisted',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: _Badge(
                        text: '${gallery.numPages}p',
                        color: Colors.black.withValues(alpha: 0.72),
                      ),
                    ),
                    if (gallery.numFavorites > 0)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: _Badge(
                          icon: Icons.favorite,
                          iconColor: scheme.primary,
                          text: Formatters.compactNumber(gallery.numFavorites),
                          color: Colors.black.withValues(alpha: 0.72),
                        ),
                      ),
                    if (language != null)
                      Positioned(
                        bottom: bottomOverlayOffset,
                        left: 6,
                        child: _Badge(
                          key: ValueKey('gallery_lang_${gallery.id}'),
                          icon: language.isTranslated && language.code != 'TL'
                              ? Icons.translate
                              : null,
                          text: language.code,
                          color: language.color.withValues(alpha: 0.88),
                        ),
                      ),
                    if (isOffline || hasProgress)
                      Positioned(
                        bottom: bottomOverlayOffset,
                        right: 6,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isOffline)
                              _Badge(
                                key: ValueKey('gallery_offline_${gallery.id}'),
                                icon: Icons.download_done,
                                iconColor: Colors.greenAccent,
                                text: '',
                                color: Colors.black.withValues(alpha: 0.76),
                              ),
                            if (isOffline && hasProgress)
                              const SizedBox(width: 4),
                            if (hasProgress)
                              _Badge(
                                key: ValueKey('gallery_progress_${gallery.id}'),
                                icon: isCompleted
                                    ? Icons.check_circle
                                    : Icons.menu_book_outlined,
                                iconColor: isCompleted
                                    ? Colors.greenAccent
                                    : scheme.primary,
                                text: totalPages > 0
                                    ? '${historyProgress.lastPage}/$totalPages'
                                    : 'p${historyProgress.lastPage}',
                                color: Colors.black.withValues(alpha: 0.76),
                              ),
                          ],
                        ),
                      ),
                    if (hasProgress && totalPages > 0)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: LinearProgressIndicator(
                          key: ValueKey('gallery_progress_bar_${gallery.id}'),
                          value: progressFraction,
                          minHeight: 3,
                          backgroundColor: Colors.black.withValues(alpha: 0.45),
                          color: isCompleted
                              ? Colors.greenAccent
                              : scheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      gallery.displayTitle(preferredTitle),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    if (suggestion != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        key: ValueKey('gallery_suggestion_${gallery.id}'),
                        children: [
                          Icon(
                            Icons.how_to_vote_outlined,
                            size: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${suggestion.score >= 0 ? '+${suggestion.score}' : '${suggestion.score}'} (${suggestion.voterCount})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (suggestion.myVote == 1)
                            Icon(
                              Icons.thumb_up,
                              key: ValueKey(
                                'gallery_suggestion_vote_${gallery.id}',
                              ),
                              size: 12,
                              color: scheme.primary,
                            )
                          else if (suggestion.myVote == -1)
                            Icon(
                              Icons.thumb_down,
                              key: ValueKey(
                                'gallery_suggestion_vote_${gallery.id}',
                              ),
                              size: 12,
                              color: Colors.redAccent,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color? iconColor;
  final Color color;

  const _Badge({
    super.key,
    required this.text,
    this.icon,
    this.iconColor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final hasText = text.isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) Icon(icon, size: 11, color: iconColor ?? Colors.white),
          if (icon != null && hasText) const SizedBox(width: 3),
          if (hasText)
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}
