import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/gallery.dart';
import '../../data/models/local_models.dart';
import '../../providers/core_providers.dart';
import 'gallery_card.dart';

int _crossAxisCountForWidth(double width) {
  if (width >= 900) return 4;
  if (width >= 600) return 3;
  return 2;
}

class GalleryGrid extends ConsumerWidget {
  final List<GalleryListItem> items;
  final ScrollController? controller;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final EdgeInsets padding;

  const GalleryGrid({
    super.key,
    required this.items,
    this.controller,
    this.shrinkWrap = false,
    this.physics,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CustomScrollView(
      controller: controller,
      shrinkWrap: shrinkWrap,
      physics: physics,
      cacheExtent: 600,
      slivers: [
        SliverGalleryGrid(items: items, padding: padding),
      ],
    );
  }
}

class SliverGalleryGrid extends ConsumerWidget {
  final List<GalleryListItem> items;
  final EdgeInsets padding;

  const SliverGalleryGrid({
    super.key,
    required this.items,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final behavior = ref.watch(
      settingsProvider.select((s) => s.blacklistedBehavior),
    );
    final visible = behavior == BlacklistedBehavior.hide
        ? items.where((e) => !e.blacklisted).toList()
        : items;

    if (visible.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    const crossAxisSpacing = 10.0;
    const mainAxisSpacing = 10.0;
    const childAspectRatio = 0.64;

    return SliverPadding(
      padding: padding,
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = _crossAxisCountForWidth(
            constraints.crossAxisExtent + padding.horizontal,
          );
          final availableWidth = constraints.crossAxisExtent;
          final cardWidth =
              ((availableWidth - crossAxisSpacing * (crossAxisCount - 1)) /
                      crossAxisCount)
                  .clamp(0.0, double.infinity);
          final cardHeight = cardWidth / childAspectRatio;
          final rowCount = (visible.length + crossAxisCount - 1) ~/ crossAxisCount;

          return SliverVariedExtentList.builder(
            itemCount: rowCount,
            addAutomaticKeepAlives: false,
            itemExtentBuilder: (rowIndex, _) =>
                rowIndex < rowCount - 1 ? cardHeight + mainAxisSpacing : cardHeight,
            itemBuilder: (context, rowIndex) {
              final start = rowIndex * crossAxisCount;
              final end = (start + crossAxisCount).clamp(0, visible.length);
              final count = end - start;
              final isFullRow = count == crossAxisCount;

              final rowChildren = <Widget>[];
              for (var i = 0; i < count; i++) {
                if (i > 0) {
                  rowChildren.add(const SizedBox(width: crossAxisSpacing));
                }
                final card = GalleryCard(gallery: visible[start + i]);
                rowChildren.add(
                  isFullRow
                      ? Expanded(child: card)
                      : SizedBox(
                          width: cardWidth,
                          height: cardHeight,
                          child: card,
                        ),
                );
              }

              return Padding(
                padding: EdgeInsets.only(
                  bottom: rowIndex < rowCount - 1 ? mainAxisSpacing : 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: rowChildren,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
