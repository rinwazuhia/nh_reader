import 'package:flutter/material.dart';

int _skeletonCrossAxisCount(double width) {
  if (width >= 900) return 4;
  if (width >= 600) return 3;
  return 2;
}

class GallerySkeletonGrid extends StatelessWidget {
  final int itemCount;
  final EdgeInsets padding;

  const GallerySkeletonGrid({
    super.key,
    this.itemCount = 8,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context) {
    final crossAxisCount =
        _skeletonCrossAxisCount(MediaQuery.sizeOf(context).width);
    return _SkeletonPulse(
      builder: (context, opacity) => GridView.builder(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          childAspectRatio: 0.64,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: itemCount,
        itemBuilder: (_, _) => _SkeletonCard(opacity: opacity),
      ),
    );
  }
}

class SliverGallerySkeletonGrid extends StatelessWidget {
  final int itemCount;
  final EdgeInsets padding;

  const SliverGallerySkeletonGrid({
    super.key,
    this.itemCount = 8,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context) {
    final crossAxisCount =
        _skeletonCrossAxisCount(MediaQuery.sizeOf(context).width);
    return _SkeletonPulse(
      builder: (_, opacity) => SliverPadding(
        padding: padding,
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: 0.64,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemCount: itemCount,
          itemBuilder: (_, _) => _SkeletonCard(opacity: opacity),
        ),
      ),
    );
  }
}

class _SkeletonPulse extends StatefulWidget {
  final Widget Function(BuildContext context, double opacity) builder;

  const _SkeletonPulse({required this.builder});

  @override
  State<_SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<_SkeletonPulse>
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
      builder: (context, _) => widget.builder(context, _opacity.value),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  final double opacity;

  const _SkeletonCard({required this.opacity});

  @override
  Widget build(BuildContext context) {
    final fill = Theme.of(context)
        .colorScheme
        .surfaceContainerHighest
        .withValues(alpha: opacity);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(color: fill),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 11,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 5),
                FractionallySizedBox(
                  widthFactor: 0.65,
                  child: Container(
                    height: 11,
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
    );
  }
}
