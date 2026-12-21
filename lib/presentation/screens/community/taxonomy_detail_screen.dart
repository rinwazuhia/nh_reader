import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/community_providers.dart';
import '../../../providers/core_providers.dart';
import '../../widgets/empty_error_view.dart';
import '../gallery_detail_screen.dart';

class TaxonomyDetailScreen extends ConsumerStatefulWidget {
  final String suggestionId;

  const TaxonomyDetailScreen({super.key, required this.suggestionId});

  @override
  ConsumerState<TaxonomyDetailScreen> createState() =>
      _TaxonomyDetailScreenState();
}

class _TaxonomyDetailScreenState extends ConsumerState<TaxonomyDetailScreen> {
  final _commentCtrl = TextEditingController();
  bool _posting = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _vote(int vote) async {
    try {
      await ref.read(communityApiProvider).voteTaxonomy(
            suggestionId: widget.suggestionId,
            vote: vote,
          );
      ref.invalidate(taxonomyDetailProvider(widget.suggestionId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Vote failed: $e')));
      }
    }
  }

  Future<void> _postComment() async {
    final body = _commentCtrl.text.trim();
    if (body.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Comment must be at least 10 characters')),
      );
      return;
    }
    setState(() => _posting = true);
    try {
      await ref.read(communityApiProvider).createTaxonomyComment(
            suggestionId: widget.suggestionId,
            body: body,
          );
      _commentCtrl.clear();
      ref.invalidate(taxonomyCommentsProvider(widget.suggestionId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Comment failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final detailAsync = ref.watch(taxonomyDetailProvider(widget.suggestionId));
    final commentsAsync =
        ref.watch(taxonomyCommentsProvider(widget.suggestionId));
    final examplesAsync =
        ref.watch(taxonomyExamplesProvider(widget.suggestionId));

    return Scaffold(
      appBar: AppBar(title: const Text('Taxonomy Suggestion')),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyErrorView(
          icon: Icons.error_outline,
          title: 'Failed to load suggestion',
          subtitle: e.toString(),
          onRetry: () =>
              ref.invalidate(taxonomyDetailProvider(widget.suggestionId)),
        ),
        data: (s) {
          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Text(
                s.displayTitle,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Status: ${s.status} • Proposed by ${s.proposer.username} • Score: ${s.score} (${s.voterCount} votes)',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if ((s.proposerNote ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(s.proposerNote!),
              ],
              if ((s.newDescription ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(s.newDescription!),
                  ),
                ),
              ],
              if (auth.isUserToken && !s.votesLocked) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => _vote(s.myVote == 1 ? 0 : 1),
                      icon: const Icon(Icons.thumb_up_outlined),
                      label: const Text('Upvote'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.tonalIcon(
                      onPressed: () => _vote(s.myVote == -1 ? 0 : -1),
                      icon: const Icon(Icons.thumb_down_outlined),
                      label: const Text('Downvote'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              Text(
                'Examples (${s.exampleCount})',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              examplesAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const Text('Could not load examples'),
                data: (ex) {
                  if (ex.result.isEmpty) return const Text('No examples.');
                  return Column(
                    children: ex.result.map((e) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          title: Text(e.gallery.englishTitle),
                          subtitle: e.note != null ? Text(e.note!) : null,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  GalleryDetailScreen(galleryId: e.gallery.id),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 18),
              Text(
                'Comments (${s.commentCount})',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (auth.isUserToken && !s.commentsLocked)
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _commentCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Add comment (min 10 chars)...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _posting ? null : _postComment,
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              commentsAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const Text('Could not load comments'),
                data: (res) {
                  if (res.result.isEmpty) return const Text('No comments.');
                  return Column(
                    children: res.result.map((c) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          title: Text(c.author.username),
                          subtitle: Text(c.body),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
