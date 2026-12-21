import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../data/models/tag.dart';
import '../../providers/core_providers.dart';
import '../../providers/gallery_providers.dart';
import '../widgets/empty_error_view.dart';
import '../widgets/gallery_grid.dart';
import '../widgets/gallery_skeleton.dart';
import '../widgets/pagination_bar.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final String? initialQuery;

  const SearchScreen({super.key, this.initialQuery});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _ctrl = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;
  List<TagModel> _suggestions = const [];
  List<String> _history = const [];

  @override
  void initState() {
    super.initState();
    _history = ref.read(localStorageProvider).loadSearchHistory();
    final initial = widget.initialQuery?.trim() ?? '';
    if (initial.isNotEmpty) {
      _ctrl.text = initial;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _submit(initial);
        }
      });
    } else {
      final existing = ref.read(searchProvider).query;
      if (existing.isNotEmpty) {
        _ctrl.text = existing;
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
    ref.read(searchProvider.notifier).search(page: page);
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final parts = value.trim().split(RegExp(r'\s+'));
    final last = parts.isNotEmpty ? parts.last : '';
    final clean = last.contains(':') ? last.split(':').last : last;
    if (clean.length < 2) {
      setState(() => _suggestions = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final tags = await ref
            .read(tagApiProvider)
            .searchTags(query: clean, limit: 12);
        if (mounted) {
          setState(() => _suggestions = tags);
        }
      } catch (_) {}
    });
  }

  void _insertTagFilter(TagModel tag) {
    final current = _ctrl.text.trim();
    final parts = current.isEmpty ? <String>[] : current.split(RegExp(r'\s+'));
    if (parts.isNotEmpty) {
      parts.removeLast();
    }
    final formattedName =
        tag.name.contains(' ') ? '"${tag.name}"' : tag.name;
    parts.add('${tag.type}:$formattedName');
    final nextText = '${parts.join(' ')} ';
    _ctrl.text = nextText;
    _ctrl.selection = TextSelection.collapsed(offset: nextText.length);
    setState(() => _suggestions = const []);
  }

  Future<void> _submit([String? overrideQuery]) async {
    final q = (overrideQuery ?? _ctrl.text).trim();
    if (q.isEmpty) return;
    _ctrl.text = q;
    setState(() => _suggestions = const []);
    FocusScope.of(context).unfocus();
    await ref.read(searchProvider.notifier).search(query: q, page: 1);
    if (mounted) {
      setState(() {
        _history = ref.read(localStorageProvider).loadSearchHistory();
      });
    }
  }

  void _showSyntaxHelp() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: ListView(
          shrinkWrap: true,
          children: const [
            Text(
              'Search Syntax Guide',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 12),
            _SyntaxRow('word', 'Match keyword in title or tags'),
            _SyntaxRow('"exact phrase"', 'Match exact phrase'),
            _SyntaxRow('-word / -artist:name', 'Exclude keyword or tag'),
            _SyntaxRow('artist:name', 'Filter by artist'),
            _SyntaxRow('tag:"big breasts"', 'Filter multi-word tag'),
            _SyntaxRow('language:english', 'Filter language'),
            _SyntaxRow('pages:>10', 'Page count comparison (> < >= <=)'),
            _SyntaxRow('favorites:>=100', 'Favorite count comparison'),
            _SyntaxRow('uploaded:<7d', 'Uploaded within last 7 days'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search'),
        actions: [
          IconButton(
            onPressed: _showSyntaxHelp,
            icon: const Icon(Icons.help_outline),
            tooltip: 'Search Syntax',
          ),
          PopupMenuButton<String>(
            initialValue: state.sort,
            icon: const Icon(Icons.sort),
            tooltip: 'Sort Order',
            onSelected: (sort) {
              if (state.hasSearched) {
                ref
                    .read(searchProvider.notifier)
                    .search(sort: sort, page: 1);
              } else {
                ref.read(searchProvider.notifier).search(
                      query: _ctrl.text,
                      sort: sort,
                      page: 1,
                    );
              }
            },
            itemBuilder: (_) => ApiConstants.searchSorts
                .map(
                  (s) => PopupMenuItem(
                    value: s,
                    child: Text('Sort: $s'),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: TextField(
              controller: _ctrl,
              textInputAction: TextInputAction.search,
              onChanged: _onQueryChanged,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'Search titles, artist:..., language:english...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_ctrl.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _ctrl.clear();
                          setState(() => _suggestions = const []);
                          ref.read(searchProvider.notifier).clear();
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: () => _submit(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_suggestions.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: _suggestions.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final t = _suggestions[i];
                  return ActionChip(
                    label: Text('${t.type}:${t.name} (${t.count})'),
                    onPressed: () => _insertTagFilter(t),
                  );
                },
              ),
            ),
          Expanded(
            child: _buildBody(state),
          ),
          if (state.hasSearched && (state.items.isNotEmpty || state.isLoading))
            PaginationBar(
              page: state.page,
              numPages: state.numPages,
              isLoading: state.isLoading,
              onPageSelected: _goToPage,
            ),
        ],
      ),
    );
  }

  Widget _buildBody(SearchState state) {
    if (!state.hasSearched) {
      if (_history.isEmpty) {
        return const EmptyErrorView(
          icon: Icons.manage_search,
          title: 'Search nhentai',
          subtitle:
              'Enter keywords or tag filters like language:english or pages:>20',
        );
      }
      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Searches',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              TextButton(
                onPressed: () async {
                  await ref.read(localStorageProvider).clearSearchHistory();
                  setState(() => _history = const []);
                },
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _history.map((q) {
              return InputChip(
                label: Text(q),
                onPressed: () => _submit(q),
                onDeleted: () async {
                  await ref.read(localStorageProvider).removeSearchQuery(q);
                  setState(() {
                    _history =
                        ref.read(localStorageProvider).loadSearchHistory();
                  });
                },
              );
            }).toList(),
          ),
        ],
      );
    }

    if (state.isLoading) {
      return const GallerySkeletonGrid(itemCount: 8);
    }
    if (state.error != null) {
      return EmptyErrorView(
        icon: Icons.error_outline,
        title: 'Search failed',
        subtitle: state.error,
        onRetry: () => ref.read(searchProvider.notifier).search(page: state.page),
      );
    }
    if (state.items.isEmpty) {
      return const EmptyErrorView(
        icon: Icons.search_off,
        title: 'No results found',
        subtitle: 'Try different keywords or fewer filters.',
      );
    }
    return GalleryGrid(controller: _scrollController, items: state.items);
  }
}

class _SyntaxRow extends StatelessWidget {
  final String code;
  final String desc;
  const _SyntaxRow(this.code, this.desc);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              code,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(desc)),
        ],
      ),
    );
  }
}
