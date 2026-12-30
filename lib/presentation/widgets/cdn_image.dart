import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../providers/core_providers.dart';

class CdnImage extends ConsumerStatefulWidget {
  final String? relativePath;
  final String? directUrl;
  final String? localFilePath;
  final bool isThumb;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final int? memCacheWidth;

  const CdnImage({
    super.key,
    this.relativePath,
    this.directUrl,
    this.localFilePath,
    this.isThumb = true,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.memCacheWidth,
  });

  @override
  ConsumerState<CdnImage> createState() => _CdnImageState();
}

class _CdnImageState extends ConsumerState<CdnImage> {
  int _mirrorAttempt = 0;

  @override
  void didUpdateWidget(covariant CdnImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.relativePath != widget.relativePath ||
        oldWidget.directUrl != widget.directUrl ||
        oldWidget.localFilePath != widget.localFilePath) {
      _mirrorAttempt = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final decodeWidth = widget.memCacheWidth ?? (widget.isThumb ? 420 : 1200);
    Widget child;

    final localPath = widget.localFilePath;
    final localFile =
        (localPath != null && localPath.isNotEmpty) ? File(localPath) : null;
    if (localFile != null && localFile.existsSync()) {
      child = Image.file(
        localFile,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        cacheWidth: decodeWidth,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => _placeholder(context, isError: true),
      );
    } else {
      final cdn = ref.watch(cdnManagerProvider);
      final isDirectAvatar =
          widget.directUrl != null && widget.directUrl!.isNotEmpty;
      final preferredIdx = ref.watch(
        settingsProvider.select(
          (s) => (isDirectAvatar || !widget.isThumb)
              ? s.preferredImageServerIndex
              : s.preferredThumbServerIndex,
        ),
      );
      final List<String> candidates;

      if (isDirectAvatar) {
        candidates = cdn.avatarCandidates(
          widget.directUrl!,
          preferredIndex: preferredIdx,
        );
      } else if (widget.relativePath != null &&
          widget.relativePath!.isNotEmpty) {
        candidates = widget.isThumb
            ? cdn.thumbCandidates(
                widget.relativePath!,
                preferredIndex: preferredIdx,
              )
            : cdn.imageCandidates(
                widget.relativePath!,
                preferredIndex: preferredIdx,
              );
      } else {
        candidates = const [];
      }

      if (candidates.isEmpty) {
        child = _placeholder(context);
      } else {
        final safeIdx = _mirrorAttempt.clamp(0, candidates.length - 1);
        final url = candidates[safeIdx];
        child = CachedNetworkImage(
          imageUrl: url,
          httpHeaders: const {'User-Agent': ApiConstants.userAgent},
          fit: widget.fit,
          width: widget.width,
          height: widget.height,
          memCacheWidth: decodeWidth,
          maxWidthDiskCache: widget.isThumb ? 500 : 1600,
          fadeInDuration: const Duration(milliseconds: 120),
          fadeOutDuration: Duration.zero,
          filterQuality: FilterQuality.medium,
          useOldImageOnUrlChange: true,
          placeholder: (_, _) => _placeholder(context),
          errorWidget: (_, _, _) {
            if (_mirrorAttempt + 1 < candidates.length) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  setState(() => _mirrorAttempt++);
                }
              });
              return _placeholder(context);
            }
            return _placeholder(context, isError: true);
          },
        );
      }
    }

    if (widget.borderRadius != null) {
      return ClipRRect(
        borderRadius: widget.borderRadius!,
        child: child,
      );
    }
    return child;
  }

  Widget _placeholder(BuildContext context, {bool isError = false}) {
    final scheme = Theme.of(context).colorScheme;
    final iconSize =
        (widget.width != null && widget.width! < 48) ? 18.0 : 28.0;
    return Container(
      width: widget.width,
      height: widget.height,
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        isError ? Icons.broken_image_outlined : Icons.image_outlined,
        color: scheme.onSurface.withValues(alpha: 0.3),
        size: iconSize,
      ),
    );
  }
}
