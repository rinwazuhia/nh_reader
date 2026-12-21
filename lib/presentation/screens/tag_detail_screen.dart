import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/api_constants.dart';
import '../../providers/auth_providers.dart';
import '../../providers/gallery_providers.dart';
import '../../providers/tag_providers.dart';
import '../widgets/empty_error_view.dart';
import '../widgets/gallery_grid.dart';
import '../widgets/pagination_bar.dart';

class TagDetailScreen extends ConsumerStatefulWidget {
  final int tagId;
  final String tagType;
  final String tagSlug;
  final String? initialName;

  const TagDetailScreen({
    super.key,
    required this.tagId,
    required this.tagType,
    required this.tagSlug,
    this.initialName,
  });

  @override
  ConsumerState<TagDetailScreen> createState() => _TagDetailScreenState();
}

class _TagDetailScreenState extends ConsumerState<TagDetailScreen> {
  String _sort = 'date';
  int _page = 1;
  bool _togglingBlacklist = false;

  Future<void> _toggleBlacklist(bool currentlyBlacklisted) async {
    setState(() => _togglingBlacklist = true);
    try {
      final notifier = ref.read(blacklistProvider.notifier);
      if (currentlyBlacklisted) {
        await notifier.removeTag(widget.tagId);
      } else {
        await notifier.addTag(widget.tagId);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            currentlyBlacklisted
                ? 'Removed from blacklist'
                : 'Added to blacklist',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Blacklist update failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _togglingBlacklist = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final blacklist = ref.watch(blacklistProvider);
    final isBlacklisted = blacklist.ids.contains(widget.tagId);
    final detailAsync =
        ref.watch(tagDetailProvider(TagSlugQuery(widget.tagType, widget.tagSlug)));
    final galleriesQuery = TaggedGalleriesQuery(
      tagId: widget.tagId,
      sort: _sort,
      page: _page,
    );
    final galleriesAsync = ref.watch(taggedGalleriesProvider(galleriesQuery));

    final titleText =
        detailAsync.valueOrNull?.name ?? widget.initialName ?? widget.tagSlug;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titleText, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              '${widget.tagType} • #${widget.tagId}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          if (auth.isAuthenticated)
            IconButton(
              onPressed: _togglingBlacklist
                  ? null
                  : () => _toggleBlacklist(isBlacklisted),
              icon: Icon(
                isBlacklisted ? Icons.block : Icons.block_outlined,
                color: isBlacklisted ? Colors.redAccent : null,
              ),
              tooltip:
                  isBlacklisted ? 'Remove from Blacklist' : 'Add to Blacklist',
            ),
          PopupMenuButton<String>(
            initialValue: _sort,
            icon: const Icon(Icons.sort),
            onSelected: (s) => setState(() {
              _sort = s;
              _page = 1;
            }),
            itemBuilder: (_) => ApiConstants.taggedSorts
                .map((s) => PopupMenuItem(value: s, child: Text('Sort: $s')))
                .toList(),
          ),
        ],
      ),
      body: Column(
        children: [
          if (detailAsync.valueOrNull != null) ...[
            if ((detailAsync.valueOrNull!.description ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    detailAsync.valueOrNull!.description!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            if ((detailAsync.valueOrNull!.links ?? []).isNotEmpty)
              SizedBox(
                height: 40,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  children: detailAsync.valueOrNull!.links!.map((link) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        avatar: const Icon(Icons.link, size: 16),
                        label: Text(
                          link.label.isNotEmpty ? link.label : link.service,
                        ),
                        onPressed: () {
                          final uri = Uri.tryParse(link.url);
                          if (uri != null) launchUrl(uri);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
          Expanded(
            child: galleriesAsync.when(
              data: (resp) {
                if (resp.result.isEmpty) {
                  return const EmptyErrorView(
                    icon: Icons.collections_outlined,
                    title: 'No galleries found for this tag',
                  );
                }
                return Column(
                  children: [
                    Expanded(child: GalleryGrid(items: resp.result)),
                    PaginationBar(
                      page: _page,
                      numPages: resp.numPages,
                      onPageSelected: (p) => setState(() => _page = p),
                    ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => EmptyErrorView(
                icon: Icons.error_outline,
                title: 'Failed to load galleries',
                subtitle: e.toString(),
                onRetry: () =>
                    ref.invalidate(taggedGalleriesProvider(galleriesQuery)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
