import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../core/utils/formatters.dart';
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
  Timer? _debounce;
  String _sort = 'popular';
  final Map<String, int> _pages = {
    for (final t in ApiConstants.tagTypes) t: 1,
  };
  List<TagModel>? _searchResults;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: ApiConstants.tagTypes.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && _searchCtrl.text.isNotEmpty) {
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
    super.dispose();
  }

  String get _currentType => ApiConstants.tagTypes[_tabController.index];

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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tags'),
        actions: [
          PopupMenuButton<String>(
            initialValue: _sort,
            icon: const Icon(Icons.sort),
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (_) => ApiConstants.tagListSorts
                .map((s) => PopupMenuItem(value: s, child: Text('Sort: $s')))
                .toList(),
          ),
        ],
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
                          setState(() => _searchResults = null);
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: _searchResults != null
                ? _buildSearchResults()
                : _TagTypePage(
                    tagType: _currentType,
                    sort: _sort,
                    page: _pages[_currentType] ?? 1,
                    onPageChanged: (p) =>
                        setState(() => _pages[_currentType] = p),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_searching) {
      return const Center(child: CircularProgressIndicator());
    }
    final list = _searchResults ?? const [];
    if (list.isEmpty) {
      return const EmptyErrorView(
        icon: Icons.sell_outlined,
        title: 'No matching tags',
      );
    }
    return ListView.separated(
      itemCount: list.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) => _TagTile(tag: list[i]),
    );
  }
}

class _TagTypePage extends ConsumerWidget {
  final String tagType;
  final String sort;
  final int page;
  final ValueChanged<int> onPageChanged;

  const _TagTypePage({
    required this.tagType,
    required this.sort,
    required this.page,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = TagsQuery(tagType: tagType, sort: sort, page: page);
    final async = ref.watch(tagsByTypeProvider(query));

    return async.when(
      data: (resp) {
        if (resp.result.isEmpty) {
          return const EmptyErrorView(
            icon: Icons.sell_outlined,
            title: 'No tags found',
          );
        }
        return Column(
          children: [
            Expanded(
              child: ListView.separated(
                itemCount: resp.result.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) => _TagTile(tag: resp.result[i]),
              ),
            ),
            PaginationBar(
              page: page,
              numPages: resp.numPages,
              onPageSelected: onPageChanged,
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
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
    return ListTile(
      title: Text(tag.name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: tag.description != null && tag.description!.isNotEmpty
          ? Text(
              tag.description!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : null,
      trailing: Chip(
        label: Text(Formatters.compactNumber(tag.count)),
        visualDensity: VisualDensity.compact,
      ),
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
    );
  }
}
