import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/api_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/tag_style.dart';
import '../../data/models/tag.dart';
import '../../providers/auth_providers.dart';
import '../../providers/gallery_providers.dart';
import '../../providers/tag_providers.dart';
import '../widgets/empty_error_view.dart';
import '../widgets/gallery_grid.dart';
import '../widgets/gallery_skeleton.dart';
import '../widgets/pagination_bar.dart';
import 'community/taxonomy_detail_screen.dart';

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
  final _scrollController = ScrollController();
  String _sort = 'date';
  int _page = 1;
  int _lastNumPages = 1;
  bool _togglingBlacklist = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  String _sortLabel(String sort) {
    switch (sort) {
      case 'date':
        return 'Latest';
      case 'popular':
        return 'Popular';
      case 'popular-today':
        return 'Today';
      case 'popular-week':
        return 'Week';
      case 'popular-month':
        return 'Month';
      case 'pending':
        return 'Pending';
      case 'pending-age':
        return 'Pending Age';
      case 'pending-votes':
        return 'Pending Votes';
      default:
        return sort;
    }
  }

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
    final slugQuery = TagSlugQuery(widget.tagType, widget.tagSlug);
    final detailAsync = ref.watch(tagDetailProvider(slugQuery));
    final galleriesQuery = TaggedGalleriesQuery(
      tagId: widget.tagId,
      sort: _sort,
      page: _page,
    );
    final galleriesAsync = ref.watch(taggedGalleriesProvider(galleriesQuery));

    final detail = detailAsync.valueOrNull;
    final galleriesResp = galleriesAsync.valueOrNull;
    if (galleriesResp != null) {
      _lastNumPages = galleriesResp.numPages;
    }

    final titleText = detail?.name ?? widget.initialName ?? widget.tagSlug;
    final typeColor = tagTypeColor(context, widget.tagType);
    final totalGalleries = galleriesResp?.total ?? detail?.count;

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
          IconButton(
            icon: const Icon(Icons.open_in_browser),
            tooltip: 'Open on Web',
            onPressed: () => launchUrl(
              Uri.parse(
                '${ApiConstants.baseUrl}/${widget.tagType}/${widget.tagSlug}/',
              ),
              mode: LaunchMode.externalApplication,
            ),
          ),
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
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(tagDetailProvider(slugQuery));
                ref.invalidate(taggedGalleriesProvider(galleriesQuery));
                await Future.wait([
                  ref
                      .read(tagDetailProvider(slugQuery).future)
                      .catchError((_) => detail ?? TagModel(
                            id: widget.tagId,
                            type: widget.tagType,
                            name: titleText,
                            slug: widget.tagSlug,
                            url: '',
                            count: 0,
                          )),
                  ref.read(taggedGalleriesProvider(galleriesQuery).future),
                ]);
              },
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _HeaderPill(
                                icon: tagTypeIcon(widget.tagType),
                                label: widget.tagType[0].toUpperCase() +
                                    widget.tagType.substring(1),
                                color: typeColor,
                              ),
                              if (totalGalleries != null)
                                _HeaderPill(
                                  key: const Key('tag_detail_total_badge'),
                                  icon: Icons.collections_bookmark_outlined,
                                  label:
                                      '${Formatters.compactNumber(totalGalleries)} galleries',
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              if (detail?.isCommunity == true)
                                const _HeaderPill(
                                  key: Key('tag_detail_community_badge'),
                                  icon: Icons.groups_2_outlined,
                                  label: 'Community',
                                  color: Colors.tealAccent,
                                ),
                            ],
                          ),
                          if ((detail?.description ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Card(
                              margin: EdgeInsets.zero,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  detail!.description!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(height: 1.35),
                                ),
                              ),
                            ),
                          ],
                          if ((detail?.pendingDescribeId ?? '')
                              .trim()
                              .isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Card(
                              key: const Key('tag_detail_pending_describe'),
                              margin: EdgeInsets.zero,
                              color: Colors.amberAccent.withValues(alpha: 0.12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color:
                                      Colors.amberAccent.withValues(alpha: 0.45),
                                ),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => TaxonomyDetailScreen(
                                      suggestionId:
                                          detail!.pendingDescribeId!.trim(),
                                    ),
                                  ),
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.description_outlined,
                                        size: 18,
                                        color: Colors.amberAccent,
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Description proposal pending',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right,
                                        size: 18,
                                        color: Colors.amberAccent,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if ((detail?.links ?? const []).isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: detail!.links!.map((link) {
                                final visual = tagLinkVisual(link.service);
                                return ActionChip(
                                  key: ValueKey(
                                    'tag_link_${link.service}_${link.handle}',
                                  ),
                                  avatar: Icon(
                                    visual.icon,
                                    size: 16,
                                    color: visual.color,
                                  ),
                                  label: Text(
                                    formatTagLinkLabel(link),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  side: BorderSide(
                                    color: visual.color.withValues(alpha: 0.45),
                                  ),
                                  backgroundColor:
                                      visual.color.withValues(alpha: 0.1),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    final uri = Uri.tryParse(link.url);
                                    if (uri != null) {
                                      launchUrl(
                                        uri,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    }
                                  },
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 46,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                        scrollDirection: Axis.horizontal,
                        itemCount: ApiConstants.taggedSorts.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (_, i) {
                          final s = ApiConstants.taggedSorts[i];
                          final isPendingSort = s.startsWith('pending');
                          final selected = _sort == s;
                          return ChoiceChip(
                            key: ValueKey('tag_detail_sort_$s'),
                            avatar: isPendingSort
                                ? Icon(
                                    Icons.how_to_vote_outlined,
                                    size: 14,
                                    color: selected
                                        ? typeColor
                                        : Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                  )
                                : null,
                            label: Text(_sortLabel(s)),
                            selected: selected,
                            selectedColor: typeColor.withValues(alpha: 0.22),
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              if (_sort == s) return;
                              _scrollToTop();
                              setState(() {
                                _sort = s;
                                _page = 1;
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  galleriesAsync.when(
                    data: (resp) {
                      if (resp.result.isEmpty) {
                        return const SliverFillRemaining(
                          hasScrollBody: false,
                          child: EmptyErrorView(
                            icon: Icons.collections_outlined,
                            title: 'No galleries found for this tag',
                          ),
                        );
                      }
                      return SliverGalleryGrid(items: resp.result);
                    },
                    loading: () => const SliverGallerySkeletonGrid(itemCount: 8),
                    error: (e, _) => SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyErrorView(
                        icon: Icons.error_outline,
                        title: 'Failed to load galleries',
                        subtitle: e.toString(),
                        onRetry: () => ref.invalidate(
                          taggedGalleriesProvider(galleriesQuery),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          PaginationBar(
            page: _page,
            numPages: galleriesResp?.numPages ?? _lastNumPages,
            isLoading: galleriesAsync.isLoading,
            onPageSelected: (p) {
              _scrollToTop();
              setState(() => _page = p);
            },
          ),
        ],
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _HeaderPill({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
