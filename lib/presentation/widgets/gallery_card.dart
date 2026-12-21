import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/gallery.dart';
import '../../data/models/local_models.dart';
import '../../providers/core_providers.dart';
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
    final isBlurred = gallery.blacklisted &&
        !forceReveal &&
        behavior == BlacklistedBehavior.blur;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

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
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                child: Text(
                  gallery.englishTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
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
    required this.text,
    this.icon,
    this.iconColor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: iconColor ?? Colors.white),
            const SizedBox(width: 3),
          ],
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
