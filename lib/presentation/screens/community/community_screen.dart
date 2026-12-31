import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/tag_style.dart';
import '../../../data/models/community.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/community_providers.dart';
import '../../../providers/core_providers.dart';
import '../../widgets/cdn_image.dart';
import '../../widgets/empty_error_view.dart';
import '../../widgets/pagination_bar.dart';
import '../account/public_user_screen.dart';
import '../gallery_detail_screen.dart';
import '../tag_detail_screen.dart';
import 'community_widgets.dart';
import 'taxonomy_detail_screen.dart';

class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _backlogScrollCtrl = ScrollController();
  final _taxonomyScrollCtrl = ScrollController();
  final _taxonomySearchCtrl = TextEditingController();

  BacklogQuery _backlogQuery = const BacklogQuery();
  int _lastBacklogNumPages = 1;

  TaxonomyQuery _taxonomyQuery = const TaxonomyQuery();
  int _lastTaxonomyNumPages = 1;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _backlogScrollCtrl.dispose();
    _taxonomyScrollCtrl.dispose();
    _taxonomySearchCtrl.dispose();
    super.dispose();
  }

  void _scrollToTop(ScrollController ctrl) {
    if (ctrl.hasClients && ctrl.offset > 0) {
      ctrl.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _openProposalSheet() async {
    final auth = ref.read(authProvider);
    if (!auth.isUserToken) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sign in with a User Token to submit a proposal'),
        ),
      );
      return;
    }
    final created = await showModalBottomSheet<TaxonomySuggestion>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const TaxonomyProposalSheet(),
    );
    if (created != null && mounted) {
      ref.invalidate(taxonomyStatsProvider);
      ref.invalidate(taxonomyListProvider(_taxonomyQuery));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Proposal submitted')),
      );
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TaxonomyDetailScreen(suggestionId: created.id),
        ),
      );
    }
  }

  Future<void> _openAdvancedFilters() async {
    final updated = await showModalBottomSheet<TaxonomyQuery>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _TaxonomyFiltersSheet(initial: _taxonomyQuery),
    );
    if (updated != null && mounted) {
      _scrollToTop(_taxonomyScrollCtrl);
      setState(() => _taxonomyQuery = updated.copyWith(page: 1));
    }
  }

  Future<void> _voteBacklog(SuggestionModel s, int vote) async {
    try {
      await ref.read(communityApiProvider).voteOnSuggestion(
            galleryId: s.galleryId,
            suggestionId: s.id,
            vote: vote,
          );
      ref.invalidate(gtsBacklogProvider(_backlogQuery));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Vote failed: $e')));
      }
    }
  }

  Future<void> _voteTaxonomy(TaxonomySuggestion s, int vote) async {
    try {
      await ref.read(communityApiProvider).voteTaxonomy(
            suggestionId: s.id,
            vote: vote,
          );
      ref.invalidate(taxonomyListProvider(_taxonomyQuery));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Vote failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Community Hub'),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_browser),
            tooltip: 'Open on Web',
            onPressed: () {
              final path = _tabs.index == 2
                  ? '/community/taxonomy'
                  : _tabs.index == 1
                      ? '/community/new-tags'
                      : '/community/backlog';
              launchUrl(
                Uri.parse('${ApiConstants.baseUrl}$path'),
                mode: LaunchMode.externalApplication,
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'GTS Backlog'),
            Tab(text: 'New Tags'),
            Tab(text: 'Taxonomy'),
          ],
        ),
      ),
      floatingActionButton: _tabs.index == 2
          ? FloatingActionButton.extended(
              key: const Key('community_propose_fab'),
              onPressed: _openProposalSheet,
              icon: const Icon(Icons.add),
              label: const Text('Propose'),
            )
          : null,
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildBacklog(auth),
          _buildNewTags(),
          _buildTaxonomy(auth),
        ],
      ),
    );
  }

  Widget _buildBacklog(AuthState auth) {
    final async = ref.watch(gtsBacklogProvider(_backlogQuery));
    final resp = async.valueOrNull;
    if (resp?.numPages != null && resp!.numPages! > 0) {
      _lastBacklogNumPages = resp.numPages!;
    } else if (resp != null && resp.hasMore && _backlogQuery.page >= _lastBacklogNumPages) {
      _lastBacklogNumPages = _backlogQuery.page + 1;
    }

    return Column(
      children: [
        SizedBox(
          height: 46,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            scrollDirection: Axis.horizontal,
            children: [
              ChoiceChip(
                key: const Key('backlog_action_all'),
                label: const Text('All'),
                selected: (_backlogQuery.action ?? '').isEmpty,
                visualDensity: VisualDensity.compact,
                onSelected: (_) {
                  _scrollToTop(_backlogScrollCtrl);
                  setState(
                    () => _backlogQuery =
                        _backlogQuery.copyWith(clearAction: true, page: 1),
                  );
                },
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                key: const Key('backlog_action_add'),
                label: const Text('Add'),
                selected: _backlogQuery.action == 'add',
                selectedColor: Colors.greenAccent.withValues(alpha: 0.22),
                visualDensity: VisualDensity.compact,
                onSelected: (_) {
                  _scrollToTop(_backlogScrollCtrl);
                  setState(
                    () => _backlogQuery =
                        _backlogQuery.copyWith(action: 'add', page: 1),
                  );
                },
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                key: const Key('backlog_action_remove'),
                label: const Text('Remove'),
                selected: _backlogQuery.action == 'remove',
                selectedColor: Colors.redAccent.withValues(alpha: 0.22),
                visualDensity: VisualDensity.compact,
                onSelected: (_) {
                  _scrollToTop(_backlogScrollCtrl);
                  setState(
                    () => _backlogQuery =
                        _backlogQuery.copyWith(action: 'remove', page: 1),
                  );
                },
              ),
              const SizedBox(width: 10),
              const VerticalDivider(width: 1, indent: 6, endIndent: 6),
              const SizedBox(width: 10),
              for (final sortOpt in const [
                ('starvation', 'asc', 'Starvation'),
                ('score', 'desc', 'Score'),
                ('votes', 'desc', 'Votes'),
                ('created_at', 'desc', 'Newest'),
              ]) ...[
                ChoiceChip(
                  label: Text(sortOpt.$3),
                  selected: _backlogQuery.sortBy == sortOpt.$1,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) {
                    _scrollToTop(_backlogScrollCtrl);
                    setState(
                      () => _backlogQuery = _backlogQuery.copyWith(
                        sortBy: sortOpt.$1,
                        sort: sortOpt.$2,
                        page: 1,
                      ),
                    );
                  },
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        Expanded(
          child: async.when(
            loading: () => const CommunityListSkeleton(),
            error: (e, _) => EmptyErrorView(
              icon: Icons.error_outline,
              title: 'Failed to load GTS backlog',
              subtitle: e.toString(),
              onRetry: () => ref.invalidate(gtsBacklogProvider(_backlogQuery)),
            ),
            data: (data) {
              if (data.result.isEmpty) {
                return const EmptyErrorView(
                  icon: Icons.inbox_outlined,
                  title: 'GTS backlog is empty',
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(gtsBacklogProvider(_backlogQuery));
                  await ref.read(gtsBacklogProvider(_backlogQuery).future);
                },
                child: ListView.separated(
                  controller: _backlogScrollCtrl,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  itemCount: data.result.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _BacklogCard(
                    row: data.result[i],
                    canVote: auth.isUserToken,
                    onVote: (v) => _voteBacklog(data.result[i].suggestion, v),
                  ),
                ),
              );
            },
          ),
        ),
        if (resp != null || _lastBacklogNumPages > 1)
          PaginationBar(
            page: _backlogQuery.page,
            numPages: _lastBacklogNumPages,
            isLoading: async.isLoading,
            onPageSelected: (p) {
              _scrollToTop(_backlogScrollCtrl);
              setState(() => _backlogQuery = _backlogQuery.copyWith(page: p));
            },
          ),
      ],
    );
  }

  Widget _buildNewTags() {
    final async = ref.watch(gtsNewTagsProvider);
    return async.when(
      loading: () => const CommunityListSkeleton(),
      error: (e, _) => EmptyErrorView(
        icon: Icons.error_outline,
        title: 'Failed to load new tags',
        subtitle: e.toString(),
        onRetry: () => ref.invalidate(gtsNewTagsProvider),
      ),
      data: (resp) {
        if (resp.result.isEmpty) {
          return const EmptyErrorView(
            icon: Icons.new_releases_outlined,
            title: 'No new community tags',
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(gtsNewTagsProvider);
            await ref.read(gtsNewTagsProvider.future);
          },
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(12),
            itemCount: resp.result.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final entry = resp.result[i];
              final tag = entry.tag;
              final color = tagTypeColor(context, tag.type);
              final hasDesc = (tag.description ?? '').trim().isNotEmpty;

              return Card(
                key: ValueKey('new_tag_card_${tag.id}'),
                margin: EdgeInsets.zero,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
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
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: color.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Icon(
                                tagTypeIcon(tag.type),
                                size: 17,
                                color: color,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${tag.type}:${tag.name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    'Created ${Formatters.relativeUnixTime(entry.createdAt)}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Text(
                                '${Formatters.compactNumber(tag.count)} galleries',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (hasDesc) ...[
                          const SizedBox(height: 8),
                          Text(
                            tag.description!.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      height: 1.3,
                                    ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        CommunityPill(
                          label: '${entry.pendingGtsCount} pending GTS',
                          color: Colors.amberAccent,
                          icon: Icons.how_to_vote_outlined,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTaxonomy(AuthState auth) {
    final stats = ref.watch(taxonomyStatsProvider).valueOrNull;
    final listAsync = ref.watch(taxonomyListProvider(_taxonomyQuery));
    final resp = listAsync.valueOrNull;
    if (resp?.numPages != null && resp!.numPages! > 0) {
      _lastTaxonomyNumPages = resp.numPages!;
    } else if (resp != null &&
        resp.hasMore == true &&
        _taxonomyQuery.page >= _lastTaxonomyNumPages) {
      _lastTaxonomyNumPages = _taxonomyQuery.page + 1;
    }

    final advCount = _taxonomyQuery.activeAdvancedFilterCount;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(taxonomyStatsProvider);
              ref.invalidate(taxonomyListProvider(_taxonomyQuery));
              await ref.read(taxonomyListProvider(_taxonomyQuery).future);
            },
            child: CustomScrollView(
              controller: _taxonomyScrollCtrl,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (stats != null)
                  SliverToBoxAdapter(
                    child: TaxonomyStatsCard(stats: stats),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: false,
                          label: Text('Open', key: Key('taxonomy_mode_open')),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text(
                            'Resolved',
                            key: Key('taxonomy_mode_resolved'),
                          ),
                        ),
                      ],
                      selected: {_taxonomyQuery.resolved},
                      onSelectionChanged: (selection) {
                        final isResolved = selection.first;
                        _scrollToTop(_taxonomyScrollCtrl);
                        setState(() {
                          _taxonomyQuery = _taxonomyQuery.copyWith(
                            resolved: isResolved,
                            sortBy: isResolved ? 'resolved_at' : 'score',
                            sort: 'desc',
                            clearHeld: isResolved,
                            page: 1,
                          );
                        });
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 44,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                      scrollDirection: Axis.horizontal,
                      children: _taxonomyQuery.resolved
                          ? [
                              for (final s in const [
                                'all',
                                'accepted',
                                'rejected',
                                'withdrawn',
                              ]) ...[
                                ChoiceChip(
                                  key: ValueKey('taxonomy_status_$s'),
                                  label: Text(
                                    s[0].toUpperCase() + s.substring(1),
                                  ),
                                  selected: _taxonomyQuery.status == s,
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) {
                                    _scrollToTop(_taxonomyScrollCtrl);
                                    setState(() {
                                      _taxonomyQuery = _taxonomyQuery.copyWith(
                                        status: s,
                                        page: 1,
                                      );
                                    });
                                  },
                                ),
                                const SizedBox(width: 6),
                              ],
                            ]
                          : [
                              for (final t in const [
                                'all',
                                'trending',
                                'active',
                                'declined',
                                'held',
                              ]) ...[
                                ChoiceChip(
                                  key: ValueKey('taxonomy_tier_$t'),
                                  label: Text(
                                    t[0].toUpperCase() + t.substring(1),
                                  ),
                                  selected: _taxonomyQuery.tier == t,
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) {
                                    _scrollToTop(_taxonomyScrollCtrl);
                                    setState(() {
                                      _taxonomyQuery = _taxonomyQuery.copyWith(
                                        tier: t,
                                        page: 1,
                                      );
                                    });
                                  },
                                ),
                                const SizedBox(width: 6),
                              ],
                            ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('taxonomy_search_field'),
                            controller: _taxonomySearchCtrl,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (v) {
                              _scrollToTop(_taxonomyScrollCtrl);
                              setState(() {
                                _taxonomyQuery = v.trim().isEmpty
                                    ? _taxonomyQuery.copyWith(
                                        clearQ: true,
                                        page: 1,
                                      )
                                    : _taxonomyQuery.copyWith(
                                        q: v.trim(),
                                        page: 1,
                                      );
                              });
                            },
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: 'Search proposals...',
                              prefixIcon: const Icon(Icons.search, size: 20),
                              suffixIcon: _taxonomySearchCtrl.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 18),
                                      onPressed: () {
                                        _taxonomySearchCtrl.clear();
                                        _scrollToTop(_taxonomyScrollCtrl);
                                        setState(() {
                                          _taxonomyQuery = _taxonomyQuery
                                              .copyWith(clearQ: true, page: 1);
                                        });
                                      },
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Badge(
                          isLabelVisible: advCount > 0,
                          label: Text('$advCount'),
                          child: IconButton.filledTonal(
                            key: const Key('taxonomy_filter_button'),
                            onPressed: _openAdvancedFilters,
                            icon: const Icon(Icons.tune),
                            tooltip: 'Advanced Filters',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                listAsync.when(
                  loading: () => const SliverFillRemaining(
                    hasScrollBody: true,
                    child: CommunityListSkeleton(itemCount: 4),
                  ),
                  error: (e, _) => SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyErrorView(
                      icon: Icons.error_outline,
                      title: 'Failed to load taxonomy',
                      subtitle: e.toString(),
                      onRetry: () =>
                          ref.invalidate(taxonomyListProvider(_taxonomyQuery)),
                    ),
                  ),
                  data: (data) {
                    if (data.result.isEmpty) {
                      return const SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyErrorView(
                          icon: Icons.ballot_outlined,
                          title: 'No taxonomy suggestions',
                          subtitle: 'Try adjusting your search or filters.',
                        ),
                      );
                    }
                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 84),
                      sliver: SliverList.separated(
                        itemCount: data.result.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final item = data.result[i];
                          return TaxonomyCard(
                            suggestion: item,
                            canVote: auth.isUserToken,
                            onVote: (v) => _voteTaxonomy(item, v),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    TaxonomyDetailScreen(suggestionId: item.id),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        PaginationBar(
          key: const Key('taxonomy_pagination_bar'),
          page: _taxonomyQuery.page,
          numPages: _lastTaxonomyNumPages,
          isLoading: listAsync.isLoading,
          onPageSelected: (p) {
            _scrollToTop(_taxonomyScrollCtrl);
            setState(
              () => _taxonomyQuery = _taxonomyQuery.copyWith(page: p),
            );
          },
        ),
      ],
    );
  }
}

class _BacklogCard extends StatelessWidget {
  final BacklogRow row;
  final bool canVote;
  final void Function(int vote) onVote;

  const _BacklogCard({
    required this.row,
    required this.canVote,
    required this.onVote,
  });

  @override
  Widget build(BuildContext context) {
    final g = row.gallery;
    final s = row.suggestion;
    final isAdd = s.action.toLowerCase() == 'add';
    final actionColor = isAdd ? Colors.greenAccent : Colors.redAccent;
    final tagColor = tagTypeColor(context, s.tag.type);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      key: ValueKey('backlog_card_${s.id}'),
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => GalleryDetailScreen(galleryId: g.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 72,
                height: 102,
                child: CdnImage(
                  relativePath: g.thumbnail,
                  isThumb: true,
                  memCacheWidth: 240,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      g.englishTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${g.numPages}p • ♥ ${Formatters.compactNumber(g.numFavorites)} • ${g.ageDays}d old',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        CommunityPill(
                          label: isAdd ? '+ ADD' : '- REMOVE',
                          color: actionColor,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: tagColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: tagColor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            '${s.tag.type}:${s.tag.name}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: tagColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if ((s.tag.description ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        s.tag.description!.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (g.tags.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: g.tags.take(4).map((t) {
                          final c = tagTypeColor(context, t.type);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              t.name,
                              style: TextStyle(
                                fontSize: 10,
                                color: c,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            if (s.proposer.id <= 0) return;
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PublicUserScreen(
                                  userId: s.proposer.id,
                                  slug: s.proposer.slug ?? '',
                                  username: s.proposer.username,
                                ),
                              ),
                            );
                          },
                          child: ClipOval(
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CdnImage(
                                directUrl: s.proposer.avatarUrl ?? '',
                                width: 18,
                                height: 18,
                                memCacheWidth: 64,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            '${s.proposer.username} • ${Formatters.relativeIsoTime(s.createdAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Text(
                          '${(s.score ?? 0) >= 0 ? '+${s.score ?? 0}' : '${s.score ?? 0}'} (${s.voterCount})',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (canVote) ...[
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.only(left: 6),
                            iconSize: 17,
                            icon: Icon(
                              Icons.thumb_up_outlined,
                              color: s.myVote == 1 ? scheme.primary : null,
                            ),
                            onPressed: () => onVote(s.myVote == 1 ? 0 : 1),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.only(left: 6),
                            iconSize: 17,
                            icon: Icon(
                              Icons.thumb_down_outlined,
                              color: s.myVote == -1 ? Colors.redAccent : null,
                            ),
                            onPressed: () => onVote(s.myVote == -1 ? 0 : -1),
                          ),
                        ],
                      ],
                    ),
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

class _TaxonomyFiltersSheet extends StatefulWidget {
  final TaxonomyQuery initial;

  const _TaxonomyFiltersSheet({required this.initial});

  @override
  State<_TaxonomyFiltersSheet> createState() => _TaxonomyFiltersSheetState();
}

class _TaxonomyFiltersSheetState extends State<_TaxonomyFiltersSheet> {
  late Set<String> _actions;
  String? _tagType;
  String? _discussion;
  String? _edited;
  String? _review;
  String? _examples;
  late String _sortBy;
  late String _sort;

  @override
  void initState() {
    super.initState();
    final rawAction = widget.initial.action ?? '';
    _actions = rawAction.isEmpty
        ? {}
        : rawAction
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet();
    _tagType = widget.initial.tagType;
    _discussion = widget.initial.discussion;
    _edited = widget.initial.edited;
    _review = widget.initial.review;
    _examples = widget.initial.examples;
    _sortBy = widget.initial.sortBy;
    _sort = widget.initial.sort;
  }

  void _reset() {
    setState(() {
      _actions = {};
      _tagType = null;
      _discussion = null;
      _edited = null;
      _review = null;
      _examples = null;
      _sortBy = widget.initial.resolved ? 'resolved_at' : 'score';
      _sort = 'desc';
    });
  }

  void _apply() {
    Navigator.pop(
      context,
      widget.initial.copyWith(
        action: _actions.isEmpty ? null : _actions.join(','),
        clearAction: _actions.isEmpty,
        tagType: _tagType,
        clearTagType: _tagType == null,
        discussion: _discussion,
        clearDiscussion: _discussion == null,
        edited: _edited,
        clearEdited: _edited == null,
        review: _review,
        clearReview: _review == null,
        examples: _examples,
        clearExamples: _examples == null,
        sortBy: _sortBy,
        sort: _sort,
        page: 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sortOptions = widget.initial.resolved
        ? const [
            ('resolved_at', 'Resolved Date'),
            ('score', 'Score'),
            ('votes', 'Votes'),
            ('comment_count', 'Comments'),
            ('last_comment_at', 'Last Comment'),
            ('created_at', 'Created Date'),
          ]
        : const [
            ('score', 'Score'),
            ('votes', 'Votes'),
            ('comment_count', 'Comments'),
            ('last_comment_at', 'Last Comment'),
            ('created_at', 'Created Date'),
          ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Advanced Filters',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  TextButton(onPressed: _reset, child: const Text('Reset')),
                ],
              ),
              const Text('Action', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: ['create', 'rename', 'merge', 'describe', 'link']
                    .map((a) {
                  final visual = taxonomyActionStyle(a);
                  return FilterChip(
                    avatar: Icon(visual.icon, size: 14, color: visual.color),
                    label: Text(visual.label),
                    selected: _actions.contains(a),
                    onSelected: (sel) {
                      setState(() {
                        if (sel) {
                          _actions.add(a);
                        } else {
                          _actions.remove(a);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _sortBy,
                      decoration: const InputDecoration(labelText: 'Sort By'),
                      items: sortOptions
                          .map(
                            (o) => DropdownMenuItem(
                              value: o.$1,
                              child: Text(o.$2),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _sortBy = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 110,
                    child: DropdownButtonFormField<String>(
                      initialValue: _sort,
                      decoration: const InputDecoration(labelText: 'Order'),
                      items: const [
                        DropdownMenuItem(value: 'desc', child: Text('Desc')),
                        DropdownMenuItem(value: 'asc', child: Text('Asc')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _sort = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: _tagType,
                decoration: const InputDecoration(labelText: 'Tag Type'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Any')),
                  ...ApiConstants.tagTypes.map(
                    (t) => DropdownMenuItem(value: t, child: Text(t)),
                  ),
                ],
                onChanged: (v) => setState(() => _tagType = v),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: _review,
                decoration: const InputDecoration(labelText: 'Review State'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Any')),
                  DropdownMenuItem(value: 'unreviewed', child: Text('Unreviewed')),
                  DropdownMenuItem(value: 'reviewed', child: Text('Reviewed')),
                  DropdownMenuItem(value: 'approved', child: Text('Approved')),
                  DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                ],
                onChanged: (v) => setState(() => _review = v),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _discussion,
                      decoration:
                          const InputDecoration(labelText: 'Discussion'),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('Any')),
                        DropdownMenuItem(
                          value: 'with',
                          child: Text('With comments'),
                        ),
                        DropdownMenuItem(
                          value: 'without',
                          child: Text('No comments'),
                        ),
                      ],
                      onChanged: (v) => setState(() => _discussion = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _examples,
                      decoration: const InputDecoration(labelText: 'Examples'),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('Any')),
                        DropdownMenuItem(
                          value: 'with',
                          child: Text('With examples'),
                        ),
                        DropdownMenuItem(
                          value: 'without',
                          child: Text('No examples'),
                        ),
                      ],
                      onChanged: (v) => setState(() => _examples = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: _edited,
                decoration: const InputDecoration(labelText: 'Edited Status'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Any')),
                  DropdownMenuItem(value: 'yes', child: Text('Edited')),
                  DropdownMenuItem(value: 'no', child: Text('Never edited')),
                ],
                onChanged: (v) => setState(() => _edited = v),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('taxonomy_filter_apply'),
                onPressed: _apply,
                child: const Text('Apply Filters'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
