import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../data/models/gallery.dart';
import '../../data/models/local_models.dart';
import '../../providers/core_providers.dart';
import '../../providers/gallery_providers.dart';
import '../widgets/cdn_image.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  final int galleryId;
  final String mediaId;
  final String title;
  final String thumbnail;
  final String? localCoverPath;
  final List<PageInfo>? onlinePages;
  final List<String>? offlinePagePaths;
  final int initialPage;

  const ReaderScreen({
    super.key,
    required this.galleryId,
    required this.mediaId,
    required this.title,
    required this.thumbnail,
    this.localCoverPath,
    this.onlinePages,
    this.offlinePagePaths,
    this.initialPage = 0,
  });

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen>
    with SingleTickerProviderStateMixin {
  static const int _pageDecodeWidth = 1200;

  late PageController _pageController;
  late ScrollController _verticalController;
  bool _verticalControllerInitialized = false;
  final TransformationController _verticalZoomCtrl = TransformationController();
  late final AnimationController _verticalZoomAnimCtrl;
  Animation<Matrix4>? _verticalZoomAnim;
  TapDownDetails? _verticalDoubleTapDetails;
  final ValueNotifier<int> _pageZoomResetSignal = ValueNotifier<int>(0);
  final Set<int> _activePointers = <int>{};
  bool _isMultiTouch = false;
  bool _isZoomed = false;

  late int _currentIndex;
  late ReaderMode _mode;
  bool _showHud = true;
  bool _isProgrammaticScroll = false;
  Timer? _progressDebounce;
  int? _pendingProgressIndex;
  ReadingHistoryNotifier? _historyNotifier;

  bool get _lockScroll => _isZoomed || _isMultiTouch;

  int get _totalPages =>
      widget.offlinePagePaths?.length ?? widget.onlinePages?.length ?? 0;

  @override
  void initState() {
    super.initState();
    _mode = ref.read(settingsProvider).readerMode;
    _historyNotifier = ref.read(readingHistoryProvider.notifier);
    _currentIndex = widget.initialPage.clamp(0, (_totalPages - 1).clamp(0, 9999));
    _pageController = PageController(initialPage: _currentIndex);
    _verticalZoomAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..addListener(() {
        if (_verticalZoomAnim != null) {
          _verticalZoomCtrl.value = _verticalZoomAnim!.value;
        }
      });
    _verticalZoomCtrl.addListener(_onVerticalTransformChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _flushProgress(_currentIndex);
      _preloadAround(_currentIndex);
      if (_mode == ReaderMode.vertical &&
          _currentIndex > 0 &&
          widget.onlinePages == null) {
        _scrollVerticalToPage(_currentIndex);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_verticalControllerInitialized) {
      final initialOffset = (_mode == ReaderMode.vertical &&
              _currentIndex > 0 &&
              widget.onlinePages != null)
          ? _verticalOffsetForPage(
              _currentIndex,
              MediaQuery.sizeOf(context).width,
            )
          : 0.0;
      _verticalController =
          ScrollController(initialScrollOffset: initialOffset);
      _verticalControllerInitialized = true;
    }
  }

  void _onVerticalTransformChanged() {
    if (_mode != ReaderMode.vertical) return;
    final zoomed = _verticalZoomCtrl.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _isZoomed && mounted) {
      setState(() => _isZoomed = zoomed);
    }
  }

  @override
  void dispose() {
    _progressDebounce?.cancel();
    if (_pendingProgressIndex != null) {
      _flushProgress(_pendingProgressIndex!);
    }
    _verticalZoomCtrl.removeListener(_onVerticalTransformChanged);
    _verticalZoomCtrl.dispose();
    _verticalZoomAnimCtrl.dispose();
    _pageZoomResetSignal.dispose();
    _pageController.dispose();
    if (_verticalControllerInitialized) {
      _verticalController.dispose();
    }
    super.dispose();
  }

  void _updatePointerCount() {
    final multi = _activePointers.length >= 2;
    if (multi != _isMultiTouch && mounted) {
      setState(() => _isMultiTouch = multi);
    }
  }

  void _animateVerticalZoomTo(Matrix4 target) {
    _verticalZoomAnimCtrl.stop();
    _verticalZoomAnim = Matrix4Tween(
      begin: _verticalZoomCtrl.value,
      end: target,
    ).animate(
      CurvedAnimation(
        parent: _verticalZoomAnimCtrl,
        curve: Curves.easeOutCubic,
      ),
    );
    _verticalZoomAnimCtrl.forward(from: 0);
  }

  void _handleVerticalDoubleTap() {
    if (_verticalZoomCtrl.value.getMaxScaleOnAxis() > 1.01) {
      _animateVerticalZoomTo(Matrix4.identity());
      return;
    }
    const scale = 2.5;
    final pos = _verticalDoubleTapDetails?.localPosition;
    final target = pos == null
        ? Matrix4.diagonal3Values(scale, scale, 1.0)
        : (Matrix4.identity()
          ..translateByDouble(-pos.dx * (scale - 1), -pos.dy * (scale - 1), 0, 1)
          ..scaleByDouble(scale, scale, 1, 1));
    _animateVerticalZoomTo(target);
  }

  void _resetZoom() {
    if (_mode == ReaderMode.vertical) {
      _animateVerticalZoomTo(Matrix4.identity());
    } else {
      _pageZoomResetSignal.value++;
    }
  }

  void _resetZoomImmediate() {
    _verticalZoomAnimCtrl.stop();
    _verticalZoomCtrl.value = Matrix4.identity();
    _pageZoomResetSignal.value++;
    _isZoomed = false;
  }

  double _pageHeight(int index, double viewportWidth) {
    final pages = widget.onlinePages;
    if (pages != null && index >= 0 && index < pages.length) {
      final p = pages[index];
      if (p.width > 0 && p.height > 0) {
        return viewportWidth * (p.height / p.width);
      }
    }
    return viewportWidth * 1.42;
  }

  double _verticalOffsetForPage(int index, double viewportWidth) {
    double offset = 0;
    final limit = index.clamp(0, _totalPages);
    for (var i = 0; i < limit; i++) {
      offset += _pageHeight(i, viewportWidth);
    }
    return offset;
  }

  int _verticalPageForOffset(
    double pixels,
    double maxScrollExtent,
    double viewportWidth,
    double viewportHeight,
  ) {
    if (_totalPages <= 1 || pixels <= 0) return 0;
    if (maxScrollExtent > 0 && pixels >= maxScrollExtent - 2) {
      return _totalPages - 1;
    }
    if (widget.onlinePages != null) {
      final focusY = pixels + viewportHeight * 0.25;
      double acc = 0;
      for (var i = 0; i < _totalPages; i++) {
        acc += _pageHeight(i, viewportWidth);
        if (focusY < acc) return i;
      }
      return _totalPages - 1;
    }
    if (maxScrollExtent <= 0) return 0;
    return ((pixels / maxScrollExtent) * (_totalPages - 1))
        .round()
        .clamp(0, _totalPages - 1);
  }

  void _scrollVerticalToPage(int index) {
    if (!mounted || !_verticalController.hasClients) return;
    final pos = _verticalController.position;
    final double targetOffset;
    if (widget.onlinePages != null) {
      targetOffset = _verticalOffsetForPage(index, MediaQuery.sizeOf(context).width);
    } else {
      targetOffset = _totalPages > 1
          ? (index / (_totalPages - 1)) * pos.maxScrollExtent
          : 0.0;
    }
    final clamped = targetOffset.clamp(0.0, pos.maxScrollExtent);
    _isProgrammaticScroll = true;
    _verticalController.jumpTo(clamped);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isProgrammaticScroll = false;
    });
  }

  void _flushProgress(int index) {
    _pendingProgressIndex = null;
    _historyNotifier?.record(
      galleryId: widget.galleryId,
      mediaId: widget.mediaId,
      title: widget.title,
      thumbnail: widget.thumbnail,
      localCoverPath: widget.localCoverPath,
      numPages: _totalPages,
      lastPage: index + 1,
    );
  }

  void _recordProgress(int index) {
    _pendingProgressIndex = index;
    _progressDebounce?.cancel();
    _progressDebounce = Timer(const Duration(milliseconds: 400), () {
      if (_pendingProgressIndex != null) {
        _flushProgress(_pendingProgressIndex!);
      }
    });
  }

  void _preloadAround(int index) {
    if (widget.onlinePages == null || !mounted) return;
    final cdn = ref.read(cdnManagerProvider);
    final serverIdx = ref.read(settingsProvider).preferredImageServerIndex;
    for (final offset in [-1, 1, 2]) {
      final target = index + offset;
      if (target >= 0 && target < widget.onlinePages!.length) {
        final url = cdn.imageUrl(
          widget.onlinePages![target].path,
          serverIndex: serverIdx,
        );
        if (url.isEmpty) continue;
        final provider = ResizeImage(
          CachedNetworkImageProvider(
            url,
            headers: const {'User-Agent': ApiConstants.userAgent},
            maxWidth: 1600,
          ),
          width: _pageDecodeWidth,
        );
        precacheImage(provider, context);
      }
    }
  }

  void _jumpTo(int index) {
    if (index < 0 || index >= _totalPages) return;
    if (_isZoomed) {
      _resetZoomImmediate();
    }
    setState(() => _currentIndex = index);
    _recordProgress(index);
    _preloadAround(index);
    if (_mode == ReaderMode.vertical) {
      _scrollVerticalToPage(index);
    } else if (_pageController.hasClients) {
      _pageController.jumpToPage(index);
    }
  }

  void _setMode(ReaderMode next) {
    if (next == _mode) return;
    _resetZoomImmediate();
    final targetIndex = _currentIndex;
    if (next == ReaderMode.vertical) {
      final initialOffset = widget.onlinePages != null
          ? _verticalOffsetForPage(targetIndex, MediaQuery.sizeOf(context).width)
          : 0.0;
      _verticalController.dispose();
      _verticalController = ScrollController(initialScrollOffset: initialOffset);
      _isProgrammaticScroll = true;
      setState(() => _mode = next);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollVerticalToPage(targetIndex);
      });
    } else {
      _pageController.dispose();
      _pageController = PageController(initialPage: targetIndex);
      setState(() => _mode = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_totalPages == 0) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(title: const Text('Reader')),
        body: const Center(
          child: Text('No pages available', style: TextStyle(color: Colors.white)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (e) {
                _activePointers.add(e.pointer);
                _updatePointerCount();
              },
              onPointerUp: (e) {
                _activePointers.remove(e.pointer);
                _updatePointerCount();
              },
              onPointerCancel: (e) {
                _activePointers.remove(e.pointer);
                _updatePointerCount();
              },
              child: _buildReaderBody(),
            ),
          ),
          if (_showHud) ...[
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top + 4,
                  left: 8,
                  right: 8,
                  bottom: 8,
                ),
                color: Colors.black.withValues(alpha: 0.72),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_isZoomed)
                      IconButton(
                        key: const Key('reader_reset_zoom'),
                        icon: const Icon(Icons.fit_screen, color: Colors.white),
                        tooltip: 'Reset zoom',
                        onPressed: _resetZoom,
                      ),
                    PopupMenuButton<ReaderMode>(
                      initialValue: _mode,
                      icon: const Icon(Icons.chrome_reader_mode,
                          color: Colors.white),
                      onSelected: _setMode,
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: ReaderMode.ltr,
                          child: Text('Horizontal (Left -> Right)'),
                        ),
                        PopupMenuItem(
                          value: ReaderMode.rtl,
                          child: Text('Manga (Right -> Left)'),
                        ),
                        PopupMenuItem(
                          value: ReaderMode.vertical,
                          child: Text('Vertical Webtoon'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 8,
                  bottom: MediaQuery.paddingOf(context).bottom + 10,
                ),
                color: Colors.black.withValues(alpha: 0.72),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${_currentIndex + 1} / $_totalPages',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: _currentIndex.toDouble(),
                            min: 0,
                            max: (_totalPages - 1).clamp(1, 9999).toDouble(),
                            divisions: _totalPages > 1 ? _totalPages - 1 : 1,
                            onChanged: (v) {
                              if (_totalPages > 1) {
                                _jumpTo(v.round());
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReaderBody() {
    if (_mode == ReaderMode.vertical) {
      final size = MediaQuery.sizeOf(context);
      final viewportWidth = size.width;
      final viewportHeight = size.height;
      final physics = _lockScroll ? const NeverScrollableScrollPhysics() : null;

      final scrollable = widget.onlinePages != null
          ? CustomScrollView(
              controller: _verticalController,
              physics: physics,
              cacheExtent: 1400,
              slivers: [
                SliverVariedExtentList.builder(
                  itemCount: _totalPages,
                  addAutomaticKeepAlives: false,
                  itemExtentBuilder: (index, _) =>
                      _pageHeight(index, viewportWidth),
                  itemBuilder: (_, index) {
                    return RepaintBoundary(
                      key: Key('reader_vertical_page_$index'),
                      child: _PageWidget(
                        onlinePage: widget.onlinePages![index],
                        fit: BoxFit.fitWidth,
                        decodeWidth: _pageDecodeWidth,
                      ),
                    );
                  },
                ),
              ],
            )
          : ListView.builder(
              controller: _verticalController,
              physics: physics,
              cacheExtent: 1400,
              addAutomaticKeepAlives: false,
              itemCount: _totalPages,
              itemBuilder: (_, index) {
                return RepaintBoundary(
                  key: Key('reader_vertical_page_$index'),
                  child: _PageWidget(
                    offlinePath: widget.offlinePagePaths?[index],
                    fit: BoxFit.fitWidth,
                    decodeWidth: _pageDecodeWidth,
                  ),
                );
              },
            );

      return NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (_isProgrammaticScroll) return false;
          if (notification is ScrollUpdateNotification) {
            final nextIndex = _verticalPageForOffset(
              notification.metrics.pixels,
              notification.metrics.maxScrollExtent,
              viewportWidth,
              viewportHeight,
            );
            if (nextIndex != _currentIndex) {
              setState(() => _currentIndex = nextIndex);
              _recordProgress(nextIndex);
              _preloadAround(nextIndex);
            }
          }
          return false;
        },
        child: GestureDetector(
          onTap: () => setState(() => _showHud = !_showHud),
          onDoubleTapDown: (details) => _verticalDoubleTapDetails = details,
          onDoubleTap: _handleVerticalDoubleTap,
          child: InteractiveViewer(
            key: const Key('reader_vertical_interactive'),
            transformationController: _verticalZoomCtrl,
            minScale: 1.0,
            maxScale: 5.0,
            panEnabled: _isZoomed,
            scaleEnabled: true,
            clipBehavior: Clip.none,
            child: scrollable,
          ),
        ),
      );
    }

    return PageView.builder(
      controller: _pageController,
      physics: _lockScroll
          ? const NeverScrollableScrollPhysics()
          : const PageScrollPhysics(),
      reverse: _mode == ReaderMode.rtl,
      allowImplicitScrolling: true,
      itemCount: _totalPages,
      onPageChanged: (index) {
        setState(() {
          _currentIndex = index;
          _isZoomed = false;
        });
        _recordProgress(index);
        _preloadAround(index);
      },
      itemBuilder: (_, index) {
        return RepaintBoundary(
          child: _ZoomablePage(
            pageIndex: index,
            onlinePage: widget.onlinePages?[index],
            offlinePath: widget.offlinePagePaths?[index],
            decodeWidth: _pageDecodeWidth,
            resetSignal: _pageZoomResetSignal,
            onZoomChanged: (zoomed) {
              if (mounted &&
                  _mode != ReaderMode.vertical &&
                  zoomed != _isZoomed) {
                setState(() => _isZoomed = zoomed);
              }
            },
            onTapUp: (details) {
              if (_isZoomed) {
                setState(() => _showHud = !_showHud);
                return;
              }
              final w = MediaQuery.sizeOf(context).width;
              final dx = details.localPosition.dx;
              if (dx < w * 0.25) {
                final target = _mode == ReaderMode.rtl
                    ? _currentIndex + 1
                    : _currentIndex - 1;
                _jumpTo(target);
              } else if (dx > w * 0.75) {
                final target = _mode == ReaderMode.rtl
                    ? _currentIndex - 1
                    : _currentIndex + 1;
                _jumpTo(target);
              } else {
                setState(() => _showHud = !_showHud);
              }
            },
          ),
        );
      },
    );
  }
}

class _ZoomablePage extends StatefulWidget {
  final int pageIndex;
  final PageInfo? onlinePage;
  final String? offlinePath;
  final int decodeWidth;
  final ValueListenable<int> resetSignal;
  final ValueChanged<bool> onZoomChanged;
  final GestureTapUpCallback onTapUp;

  const _ZoomablePage({
    required this.pageIndex,
    this.onlinePage,
    this.offlinePath,
    required this.decodeWidth,
    required this.resetSignal,
    required this.onZoomChanged,
    required this.onTapUp,
  });

  @override
  State<_ZoomablePage> createState() => _ZoomablePageState();
}

class _ZoomablePageState extends State<_ZoomablePage>
    with SingleTickerProviderStateMixin {
  final TransformationController _ctrl = TransformationController();
  late final AnimationController _animController;
  Animation<Matrix4>? _zoomAnimation;
  TapDownDetails? _doubleTapDetails;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..addListener(() {
        if (_zoomAnimation != null) {
          _ctrl.value = _zoomAnimation!.value;
        }
      });
    _ctrl.addListener(_onTransformChanged);
    widget.resetSignal.addListener(_onResetSignal);
  }

  @override
  void didUpdateWidget(covariant _ZoomablePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetSignal != widget.resetSignal) {
      oldWidget.resetSignal.removeListener(_onResetSignal);
      widget.resetSignal.addListener(_onResetSignal);
    }
  }

  void _onTransformChanged() {
    final zoomed = _ctrl.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _isZoomed) {
      if (mounted) {
        setState(() => _isZoomed = zoomed);
      } else {
        _isZoomed = zoomed;
      }
      widget.onZoomChanged(zoomed);
    }
  }

  void _onResetSignal() {
    if (_ctrl.value.getMaxScaleOnAxis() > 1.01) {
      _animateTo(Matrix4.identity());
    }
  }

  @override
  void dispose() {
    widget.resetSignal.removeListener(_onResetSignal);
    _ctrl.removeListener(_onTransformChanged);
    _ctrl.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _animateTo(Matrix4 target) {
    _animController.stop();
    _zoomAnimation = Matrix4Tween(
      begin: _ctrl.value,
      end: target,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward(from: 0);
  }

  void _handleDoubleTap() {
    if (_ctrl.value.getMaxScaleOnAxis() > 1.01) {
      _animateTo(Matrix4.identity());
      return;
    }
    const scale = 2.5;
    final pos = _doubleTapDetails?.localPosition;
    final target = pos == null
        ? Matrix4.diagonal3Values(scale, scale, 1.0)
        : (Matrix4.identity()
          ..translateByDouble(-pos.dx * (scale - 1), -pos.dy * (scale - 1), 0, 1)
          ..scaleByDouble(scale, scale, 1, 1));
    _animateTo(target);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapUp: widget.onTapUp,
      onDoubleTapDown: (details) => _doubleTapDetails = details,
      onDoubleTap: _handleDoubleTap,
      child: InteractiveViewer(
        key: Key('reader_page_interactive_${widget.pageIndex}'),
        transformationController: _ctrl,
        minScale: 1.0,
        maxScale: 5.0,
        panEnabled: _isZoomed,
        scaleEnabled: true,
        clipBehavior: Clip.none,
        child: SizedBox.expand(
          child: Center(
            child: _PageWidget(
              onlinePage: widget.onlinePage,
              offlinePath: widget.offlinePath,
              fit: BoxFit.contain,
              decodeWidth: widget.decodeWidth,
            ),
          ),
        ),
      ),
    );
  }
}

class _PageWidget extends StatelessWidget {
  final PageInfo? onlinePage;
  final String? offlinePath;
  final BoxFit fit;
  final int decodeWidth;

  const _PageWidget({
    this.onlinePage,
    this.offlinePath,
    required this.fit,
    required this.decodeWidth,
  });

  @override
  Widget build(BuildContext context) {
    if (offlinePath != null) {
      return CdnImage(
        localFilePath: offlinePath,
        isThumb: false,
        memCacheWidth: decodeWidth,
        fit: fit,
      );
    }
    return CdnImage(
      relativePath: onlinePage?.path,
      isThumb: false,
      memCacheWidth: decodeWidth,
      fit: fit,
    );
  }
}
