import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/api_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/tag_style.dart';
import '../../data/models/tag.dart';
import '../../providers/core_providers.dart';
import '../../providers/tag_providers.dart';
import '../widgets/empty_error_view.dart';
import '../widgets/pagination_bar.dart';
import 'tag_detail_screen.dart';

class TagsScreen extends ConsumerStatefulWidget {
  const TagsScreen({super.key});

  @override
  ConsumerState<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends ConsumerState<TagsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;
  String _sort = 'popular';
  final Map<String, int> _pages = {
    for (final t in ApiConstants.tagTypes) t: 1,
  };
  final Map<String, int> _lastNumPages = {};
  final Map<String, int?> _lastTotals = {};
  final Map<String, Map<String, List<int>?>?> _lastAlphabets = {};
  List<TagModel>? _searchResults;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: ApiConstants.tagTypes.length, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      _scrollToTop();
      if (_searchCtrl.text.trim().isNotEmpty) {
        _runTagSearch(_searchCtrl.text);
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabController.dispose();
    _searchCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String get _currentType => ApiConstants.tagTypes[_tabController.index];

  void _scrollToTop() {
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  void _setSort(String nextSort) {
    if (_sort == nextSort) return;
    _scrollToTop();
    setState(() {
      _sort = nextSort;
      _pages[_currentType] = 1;
    });
  }

  void _setPage(int page) {
    _scrollToTop();
    setState(() => _pages[_currentType] = page);
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    if (val.trim().isEmpty) {
      setState(() {
        _searchResults = null;
        _searching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _runTagSearch(val);
    });
  }

  Future<void> _runTagSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    setState(() => _searching = true);
    try {
      final list = await ref
          .read(tagApiProvider)
          .searchTags(type: _currentType, query: trimmed, limit: 40);
      if (mounted) {
        setState(() {
          _searchResults = list;
          _searching = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPage = _pages[_currentType] ?? 1;
    final query = TagsQuery(
      tagType: _currentType,
      sort: _sort,
      page: currentPage,
    );
    final isSearching = _searchResults != null || _searching;
    final asyncTags = isSearching ? null : ref.watch(tagsByTypeProvider(query));
    final loadedResp = asyncTags?.valueOrNull;

    if (loadedResp != null) {
      _lastNumPages[_currentType] = loadedResp.numPages;
      _lastTotals[_currentType] = loadedResp.total;
      if (_sort == 'name') {
        _lastAlphabets[_currentType] = loadedResp.alphabet;
      }
    }

    final totalCount = loadedResp?.total ?? _lastTotals[_currentType];
    final activeAlphabet = _sort == 'name'
        ? (loadedResp?.alphabet ?? _lastAlphabets[_currentType])
        : null;
    final accentColor = tagTypeColor(context, _currentType);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tags'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: ApiConstants.tagTypes
              .map((t) => Tab(text: t[0].toUpperCase() + t.substring(1)))
              .toList(),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Filter $_currentType by prefix...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {
                            _searchResults = null;
                            _searching = false;
                          });
                        },
                      )
                    : null,
              ),
            ),
          ),
          if (!isSearching) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      totalCount != null
                          ? '${NumberFormat.decimalPattern().format(totalCount)} ${_currentType}s'
                          : 'Browsing $_currentType',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  ChoiceChip(
                    key: const Key('tags_sort_popular'),
                    label: const Text('Popular'),
                    selected: _sort == 'popular',
                    onSelected: (_) => _setSort('popular'),
                    visualDensity: VisualDensity.compact,
                    selectedColor: accentColor.withValues(alpha: 0.22),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    key: const Key('tags_sort_name'),
                    label: const Text('A–Z'),
                    selected: _sort == 'name',
                    onSelected: (_) => _setSort('name'),
                    visualDensity: VisualDensity.compact,
                    selectedColor: accentColor.withValues(alpha: 0.22),
                  ),
                ],
              ),
            ),
            if (_sort == 'name' &&
                activeAlphabet != null &&
                activeAlphabet.isNotEmpty)
              _AlphabetJumpBar(
                alphabet: activeAlphabet,
                currentPage: currentPage,
                accentColor: accentColor,
                onSelectPage: _setPage,
              ),
          ],
          Expanded(
            child: isSearching
                ? _buildSearchResults()
                : _TagTypePage(
                    query: query,
                    async: asyncTags!,
                    scrollController: _scrollController,
                  ),
          ),
          if (!isSearching &&
              (loadedResp != null || _lastNumPages.containsKey(_currentType)))
            PaginationBar(
              page: currentPage,
              numPages:
                  loadedResp?.numPages ?? _lastNumPages[_currentType] ?? 1,
              isLoading: asyncTags?.isLoading ?? false,
              onPageSelected: _setPage,
            ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_searching) {
      return const _TagListSkeleton();
    }
    final list = _searchResults ?? const [];
    if (list.isEmpty) {
      return const EmptyErrorView(
        icon: Icons.sell_outlined,
        title: 'No matching tags',
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 10, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${list.length} matching $_currentType',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              TextButton(
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() {
                    _searchResults = null;
                    _searching = false;
                  });
                },
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (_, i) => _TagTile(tag: list[i]),
          ),
        ),
      ],
    );
  }
}

class _AlphabetJumpBar extends StatelessWidget {
  final Map<String, List<int>?> alphabet;
  final int currentPage;
  final Color accentColor;
  final ValueChanged<int> onSelectPage;

  const _AlphabetJumpBar({
    required this.alphabet,
    required this.currentPage,
    required this.accentColor,
    required this.onSelectPage,
  });

  List<String> _orderedKeys() {
    const canonical = [
      '#',
      'A',
      'B',
      'C',
      'D',
      'E',
      'F',
      'G',
      'H',
      'I',
      'J',
      'K',
      'L',
      'M',
      'N',
      'O',
      'P',
      'Q',
      'R',
      'S',
      'T',
      'U',
      'V',
      'W',
      'X',
      'Y',
      'Z',
    ];
    final keys = <String>[
      for (final k in canonical)
        if (alphabet.containsKey(k)) k,
      for (final k in alphabet.keys)
        if (!canonical.contains(k)) k,
    ];
    return keys;
  }

  @override
  Widget build(BuildContext context) {
    final keys = _orderedKeys();
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      key: const Key('tags_alphabet_bar'),
      height: 38,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
        scrollDirection: Axis.horizontal,
        itemCount: keys.length,
        separatorBuilder: (_, _) => const SizedBox(width: 4),
        itemBuilder: (_, i) {
          final letter = keys[i];
          final range = alphabet[letter];
          final enabled = range != null && range.isNotEmpty;
          final targetPage = enabled ? range.first : null;
          final isActive = enabled &&
              currentPage >= range.first &&
              currentPage <= (range.length > 1 ? range.last : range.first);

          return Material(
            color: isActive
                ? accentColor.withValues(alpha: 0.24)
                : scheme.surfaceContainerHighest
                    .withValues(alpha: enabled ? 0.85 : 0.35),
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              key: ValueKey('alphabet_letter_$letter'),
              borderRadius: BorderRadius.circular(8),
              onTap: targetPage != null ? () => onSelectPage(targetPage) : null,
              child: Container(
                constraints: const BoxConstraints(minWidth: 32),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isActive
                        ? accentColor.withValues(alpha: 0.8)
                        : Colors.transparent,
                  ),
                ),
                child: Text(
                  letter,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                    color: !enabled
                        ? scheme.onSurface.withValues(alpha: 0.3)
                        : isActive
                            ? accentColor
                            : scheme.onSurface,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TagTypePage extends ConsumerWidget {
  final TagsQuery query;
  final AsyncValue<TagPaginatedResponse> async;
  final ScrollController scrollController;

  const _TagTypePage({
    required this.query,
    required this.async,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return async.when(
      data: (resp) {
        if (resp.result.isEmpty) {
          return const EmptyErrorView(
            icon: Icons.sell_outlined,
            title: 'No tags found',
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(tagsByTypeProvider(query));
            await ref.read(tagsByTypeProvider(query).future);
          },
          child: ListView.separated(
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            itemCount: resp.result.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (_, i) => _TagTile(tag: resp.result[i]),
          ),
        );
      },
      loading: () => const _TagListSkeleton(),
      error: (e, _) => EmptyErrorView(
        icon: Icons.error_outline,
        title: 'Failed to load tags',
        subtitle: e.toString(),
        onRetry: () => ref.invalidate(tagsByTypeProvider(query)),
      ),
    );
  }
}

class _TagTile extends StatelessWidget {
  final TagModel tag;

  const _TagTile({required this.tag});

  @override
  Widget build(BuildContext context) {
    final color = tagTypeColor(context, tag.type);
    final linkCount = tag.links?.length ?? 0;
    final hasDescription = (tag.description ?? '').trim().isNotEmpty;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => TagDetailScreen(
                tagId: tag.id,
                tagType: tag.type,
                tagSlug: tag.slug,
                initialName: tag.name,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment: hasDescription
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withValues(alpha: 0.45)),
                ),
                child: Icon(tagTypeIcon(tag.type), size: 18, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            tag.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (tag.isCommunity == true) ...[
                          const SizedBox(width: 6),
                          Container(
                            key: ValueKey('tag_community_badge_${tag.id}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.tealAccent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Colors.tealAccent.withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Text(
                              'Community',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.tealAccent,
                              ),
                            ),
                          ),
                        ],
                        if (linkCount > 0) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.link,
                            size: 13,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '$linkCount',
                            style:
                                Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                        ],
                      ],
                    ),
                    if (hasDescription) ...[
                      const SizedBox(height: 3),
                      Text(
                        tag.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              height: 1.25,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withValues(alpha: 0.35)),
                ),
                child: Text(
                  Formatters.compactNumber(tag.count),
                  style: TextStyle(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.w700,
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

class _TagListSkeleton extends StatefulWidget {
  const _TagListSkeleton();

  @override
  State<_TagListSkeleton> createState() => _TagListSkeletonState();
}

class _TagListSkeletonState extends State<_TagListSkeleton>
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
      builder: (context, _) {
        final fill = Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: _opacity.value);
        return ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          itemCount: 10,
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (_, _) => Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(
                          widthFactor: 0.55,
                          child: Container(
                            height: 12,
                            decoration: BoxDecoration(
                              color: fill,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        FractionallySizedBox(
                          widthFactor: 0.85,
                          child: Container(
                            height: 10,
                            decoration: BoxDecoration(
                              color: fill,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 44,
                    height: 24,
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
