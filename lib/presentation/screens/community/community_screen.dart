import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/formatters.dart';
import '../../../providers/community_providers.dart';
import '../../widgets/cdn_image.dart';
import '../../widgets/empty_error_view.dart';
import '../gallery_detail_screen.dart';
import '../tag_detail_screen.dart';
import 'taxonomy_detail_screen.dart';

class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  int _backlogPage = 1;
  bool _showResolvedTaxonomy = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community Hub'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'GTS Backlog'),
            Tab(text: 'New Tags'),
            Tab(text: 'Taxonomy'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildBacklog(),
          _buildNewTags(),
          _buildTaxonomy(),
        ],
      ),
    );
  }

  Widget _buildBacklog() {
    final async = ref.watch(gtsBacklogProvider(_backlogPage));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyErrorView(
        icon: Icons.error_outline,
        title: 'Failed to load GTS backlog',
        subtitle: e.toString(),
        onRetry: () => ref.invalidate(gtsBacklogProvider(_backlogPage)),
      ),
      data: (resp) {
        if (resp.result.isEmpty) {
          return const EmptyErrorView(
            icon: Icons.inbox_outlined,
            title: 'GTS backlog is empty',
          );
        }
        return Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: resp.result.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final row = resp.result[i];
                  return Card(
                    child: ListTile(
                      leading: SizedBox(
                        width: 44,
                        height: 62,
                        child: CdnImage(
                          relativePath: row.gallery.thumbnail,
                          isThumb: true,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      title: Text(
                        row.gallery.englishTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${row.suggestion.action.toUpperCase()} ${row.suggestion.tag.type}:${row.suggestion.tag.name} • Score ${row.suggestion.score ?? 0}',
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              GalleryDetailScreen(galleryId: row.gallery.id),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _backlogPage > 1
                        ? () => setState(() => _backlogPage--)
                        : null,
                    child: const Text('Prev'),
                  ),
                  Text('Page $_backlogPage'),
                  TextButton(
                    onPressed: resp.hasMore
                        ? () => setState(() => _backlogPage++)
                        : null,
                    child: const Text('Next'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNewTags() {
    final async = ref.watch(gtsNewTagsProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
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
        return ListView.separated(
          itemCount: resp.result.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final entry = resp.result[i];
            return ListTile(
              title: Text('${entry.tag.type}:${entry.tag.name}'),
              subtitle: Text(
                'Created ${Formatters.relativeUnixTime(entry.createdAt)} • ${entry.pendingGtsCount} pending GTS',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TagDetailScreen(
                    tagId: entry.tag.id,
                    tagType: entry.tag.type,
                    tagSlug: entry.tag.slug,
                    initialName: entry.tag.name,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTaxonomy() {
    final stats = ref.watch(taxonomyStatsProvider);
    final query = TaxonomyQuery(resolved: _showResolvedTaxonomy);
    final listAsync = ref.watch(taxonomyListProvider(query));

    return Column(
      children: [
        if (stats.valueOrNull != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _Stat('Pending', stats.valueOrNull!.pending),
                    _Stat('Accepted 30d', stats.valueOrNull!.accepted30d),
                    _Stat('Created 30d', stats.valueOrNull!.created30d),
                  ],
                ),
              ),
            ),
          ),
        SwitchListTile(
          title: const Text('Show Resolved Suggestions'),
          value: _showResolvedTaxonomy,
          onChanged: (v) => setState(() => _showResolvedTaxonomy = v),
        ),
        Expanded(
          child: listAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => EmptyErrorView(
              icon: Icons.error_outline,
              title: 'Failed to load taxonomy',
              subtitle: e.toString(),
              onRetry: () => ref.invalidate(taxonomyListProvider(query)),
            ),
            data: (resp) {
              if (resp.result.isEmpty) {
                return const EmptyErrorView(
                  icon: Icons.ballot_outlined,
                  title: 'No taxonomy suggestions',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: resp.result.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final item = resp.result[i];
                  return Card(
                    child: ListTile(
                      title: Text(
                        item.displayTitle,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${item.status.toUpperCase()} • Score ${item.score} • ${item.commentCount} comments • by ${item.proposer.username}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              TaxonomyDetailScreen(suggestionId: item.id),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final int value;
  const _Stat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value.toString(),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
