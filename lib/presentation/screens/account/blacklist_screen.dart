import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/tag.dart';
import '../../../providers/core_providers.dart';
import '../../../providers/gallery_providers.dart';
import '../../widgets/empty_error_view.dart';

class BlacklistScreen extends ConsumerStatefulWidget {
  const BlacklistScreen({super.key});

  @override
  ConsumerState<BlacklistScreen> createState() => _BlacklistScreenState();
}

class _BlacklistScreenState extends ConsumerState<BlacklistScreen> {
  final _searchCtrl = TextEditingController();
  List<TagModel> _results = const [];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchTags(String query) async {
    if (query.trim().length < 2) {
      setState(() => _results = const []);
      return;
    }
    try {
      final list = await ref
          .read(tagApiProvider)
          .searchTags(query: query.trim(), limit: 10);
      if (mounted) setState(() => _results = list);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final blacklist = ref.watch(blacklistProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Blacklist')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _searchTags,
              decoration: const InputDecoration(
                hintText: 'Search tags to blacklist...',
                prefixIcon: Icon(Icons.add_circle_outline),
              ),
            ),
          ),
          if (_results.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: _results.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final t = _results[i];
                  return ActionChip(
                    label: Text('+ ${t.type}:${t.name}'),
                    onPressed: () async {
                      await ref
                          .read(blacklistProvider.notifier)
                          .addTag(t.id);
                      _searchCtrl.clear();
                      if (mounted) setState(() => _results = const []);
                    },
                  );
                },
              ),
            ),
          Expanded(
            child: blacklist.isLoading && blacklist.tags.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : blacklist.error != null && blacklist.tags.isEmpty
                    ? EmptyErrorView(
                        icon: Icons.error_outline,
                        title: 'Failed to load blacklist',
                        subtitle: blacklist.error,
                        onRetry: () =>
                            ref.read(blacklistProvider.notifier).load(),
                      )
                    : blacklist.tags.isEmpty
                        ? const EmptyErrorView(
                            icon: Icons.check_circle_outline,
                            title: 'No blacklisted tags',
                          )
                        : ListView.separated(
                            itemCount: blacklist.tags.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final t = blacklist.tags[i];
                              return ListTile(
                                title: Text('${t.type}:${t.name}'),
                                subtitle: Text('${t.count} galleries'),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => ref
                                      .read(blacklistProvider.notifier)
                                      .removeTag(t.id),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
