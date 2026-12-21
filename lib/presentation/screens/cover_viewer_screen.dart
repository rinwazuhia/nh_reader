import 'package:flutter/material.dart';
import '../widgets/cdn_image.dart';

class CoverViewerScreen extends StatefulWidget {
  final String heroTag;
  final String title;
  final String? relativePath;
  final String? localFilePath;

  const CoverViewerScreen({
    super.key,
    required this.heroTag,
    required this.title,
    this.relativePath,
    this.localFilePath,
  });

  @override
  State<CoverViewerScreen> createState() => _CoverViewerScreenState();
}

class _CoverViewerScreenState extends State<CoverViewerScreen>
    with SingleTickerProviderStateMixin {
  final TransformationController _ctrl = TransformationController();
  late final AnimationController _animController;
  Animation<Matrix4>? _zoomAnimation;
  TapDownDetails? _doubleTapDetails;
  bool _showHud = true;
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
  }

  void _onTransformChanged() {
    final zoomed = _ctrl.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _isZoomed && mounted) {
      setState(() => _isZoomed = zoomed);
    }
  }

  @override
  void dispose() {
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

  void _resetZoom() {
    _animateTo(Matrix4.identity());
  }

  void _handleDoubleTap() {
    if (_ctrl.value.getMaxScaleOnAxis() > 1.01) {
      _resetZoom();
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
    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.94),
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => setState(() => _showHud = !_showHud),
              onDoubleTapDown: (d) => _doubleTapDetails = d,
              onDoubleTap: _handleDoubleTap,
              child: InteractiveViewer(
                key: const Key('cover_viewer_interactive'),
                transformationController: _ctrl,
                minScale: 1.0,
                maxScale: 5.0,
                clipBehavior: Clip.none,
                child: SizedBox.expand(
                  child: Center(
                    child: Hero(
                      tag: widget.heroTag,
                      child: CdnImage(
                        relativePath: widget.relativePath,
                        localFilePath: widget.localFilePath,
                        isThumb: true,
                        fit: BoxFit.contain,
                        memCacheWidth: 1200,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_showHud)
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
                color: Colors.black.withValues(alpha: 0.65),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('cover_viewer_close'),
                      icon: const Icon(Icons.close, color: Colors.white),
                      tooltip: 'Close',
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
                        key: const Key('cover_viewer_reset'),
                        icon: const Icon(Icons.fit_screen, color: Colors.white),
                        tooltip: 'Reset zoom',
                        onPressed: _resetZoom,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
