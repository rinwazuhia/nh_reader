import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/community.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/community_providers.dart';
import '../../../providers/core_providers.dart';
import '../../widgets/cdn_image.dart';
import '../../widgets/empty_error_view.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/user_role_badges.dart';
import '../account/public_user_screen.dart';
import '../gallery_detail_screen.dart';
import 'community_widgets.dart';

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
  int _commentPage = 1;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  void _openUser(int id, String? slug, String username) {
    if (id <= 0) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PublicUserScreen(
          userId: id,
          slug: slug ?? '',
          username: username,
        ),
      ),
    );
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
      setState(() => _commentPage = 1);
      ref.invalidate(
        taxonomyCommentsPageProvider(
          TaxonomyCommentsQuery(widget.suggestionId, page: 1),
        ),
      );
      ref.invalidate(taxonomyDetailProvider(widget.suggestionId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Comment failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _flagComment(TaxonomyComment c) async {
    var cat = 'spam';
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Report Comment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: cat,
                items: ApiConstants.flagCategories
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) => setDlg(() => cat = v ?? 'spam'),
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(labelText: 'Reason (optional)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Report'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      try {
        await ref.read(communityApiProvider).flagTaxonomyComment(
              suggestionId: widget.suggestionId,
              commentId: c.id,
              category: cat,
              reason: reasonCtrl.text.trim(),
            );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Comment reported')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Report failed: $e')),
          );
        }
      }
    }
  }

  Future<void> _addExampleDialog() async {
    final galleryCtrl = TextEditingController();
    final pagesCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Example Gallery'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: galleryCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Gallery ID',
                hintText: 'e.g. 452249',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: pagesCtrl,
              decoration: const InputDecoration(
                labelText: 'Pages (optional)',
                hintText: 'e.g. 1, 2, 5',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final galleryId = int.tryParse(galleryCtrl.text.trim());
    if (galleryId == null || galleryId <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid Gallery ID')),
        );
      }
      return;
    }
    final pages = pagesCtrl.text
        .split(',')
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .where((p) => p > 0)
        .toList();
    try {
      await ref.read(communityApiProvider).addTaxonomyExample(
            suggestionId: widget.suggestionId,
            galleryId: galleryId,
            pages: pages,
            note: noteCtrl.text.trim(),
          );
      ref.invalidate(taxonomyExamplesProvider(widget.suggestionId));
      ref.invalidate(taxonomyDetailProvider(widget.suggestionId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Example added')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Add example failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final detailAsync = ref.watch(taxonomyDetailProvider(widget.suggestionId));
    final commentsQuery =
        TaxonomyCommentsQuery(widget.suggestionId, page: _commentPage);
    final commentsAsync = ref.watch(taxonomyCommentsPageProvider(commentsQuery));
    final examplesAsync =
        ref.watch(taxonomyExamplesProvider(widget.suggestionId));
    final editsAsync = ref.watch(taxonomyEditsProvider(widget.suggestionId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Taxonomy Suggestion'),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_browser),
            tooltip: 'Open on Web',
            onPressed: () {
              launchUrl(
                Uri.parse(
                  '${ApiConstants.baseUrl}/taxonomy/${widget.suggestionId}/',
                ),
                mode: LaunchMode.externalApplication,
              );
            },
          ),
        ],
      ),
      body: detailAsync.when(
        loading: () => const CommunityListSkeleton(itemCount: 4),
        error: (e, _) => EmptyErrorView(
          icon: Icons.error_outline,
          title: 'Failed to load suggestion',
          subtitle: e.toString(),
          onRetry: () =>
              ref.invalidate(taxonomyDetailProvider(widget.suggestionId)),
        ),
        data: (s) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          final actionVisual = taxonomyActionStyle(s.action);
          final statusVisual = taxonomyStatusStyle(s.status);

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(taxonomyDetailProvider(widget.suggestionId));
              ref.invalidate(taxonomyCommentsPageProvider(commentsQuery));
              ref.invalidate(taxonomyExamplesProvider(widget.suggestionId));
              ref.invalidate(taxonomyEditsProvider(widget.suggestionId));
              await ref.read(
                taxonomyDetailProvider(widget.suggestionId).future,
              );
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(14),
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            CommunityPill(
                              label: actionVisual.label,
                              color: actionVisual.color,
                              icon: actionVisual.icon,
                            ),
                            CommunityPill(
                              label: statusVisual.label,
                              color: statusVisual.color,
                            ),
                            if ((s.tier ?? '').isNotEmpty)
                              CommunityPill(
                                label: s.tier!.toUpperCase(),
                                color: s.tier == 'trending'
                                    ? Colors.orangeAccent
                                    : Colors.lightBlueAccent,
                              ),
                            if (s.votesLocked)
                              const CommunityPill(
                                label: 'Votes Locked',
                                color: Colors.grey,
                                icon: Icons.lock_outline,
                              ),
                            if (s.commentsLocked || s.commentsClosed)
                              const CommunityPill(
                                label: 'Comments Closed',
                                color: Colors.grey,
                                icon: Icons.comments_disabled_outlined,
                              ),
                            if (s.examplesLocked)
                              const CommunityPill(
                                label: 'Examples Locked',
                                color: Colors.grey,
                                icon: Icons.lock_outline,
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TaxonomyDiffPreview(
                          suggestion: s,
                          maxDescriptionLines: 20,
                        ),
                        if ((s.proposerNote ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            s.proposerNote!.trim(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.38,
                            ),
                          ),
                        ],
                        const Divider(height: 22),
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => _openUser(
                                s.proposer.id,
                                s.proposer.slug,
                                s.proposer.username,
                              ),
                              child: ClipOval(
                                child: SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CdnImage(
                                    directUrl: s.proposer.avatarUrl ?? '',
                                    width: 28,
                                    height: 28,
                                    memCacheWidth: 96,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _openUser(
                                  s.proposer.id,
                                  s.proposer.slug,
                                  s.proposer.username,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.proposer.username,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      'Proposed ${Formatters.relativeIsoTime(s.createdAt)}'
                                      '${(s.editedAt ?? '').isNotEmpty ? ' • Edited ${Formatters.relativeIsoTime(s.editedAt)}' : ''}',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  s.score >= 0 ? '+${s.score}' : '${s.score}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    color: s.score > 0
                                        ? Colors.greenAccent
                                        : s.score < 0
                                            ? Colors.redAccent
                                            : scheme.onSurface,
                                  ),
                                ),
                                Text(
                                  '${s.voterCount} votes',
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (auth.isUserToken && !s.votesLocked) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.tonalIcon(
                                  onPressed: () =>
                                      _vote(s.myVote == 1 ? 0 : 1),
                                  icon: Icon(
                                    Icons.thumb_up_outlined,
                                    color: s.myVote == 1
                                        ? scheme.primary
                                        : null,
                                  ),
                                  label: const Text('Upvote'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.tonalIcon(
                                  onPressed: () =>
                                      _vote(s.myVote == -1 ? 0 : -1),
                                  icon: Icon(
                                    Icons.thumb_down_outlined,
                                    color: s.myVote == -1
                                        ? Colors.redAccent
                                        : null,
                                  ),
                                  label: const Text('Downvote'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (s.status != 'pending') ...[
                  const SizedBox(height: 12),
                  Card(
                    key: const Key('taxonomy_resolution_card'),
                    margin: EdgeInsets.zero,
                    color: statusVisual.color.withValues(alpha: 0.08),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: statusVisual.color.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CommunityPill(
                                label: statusVisual.label,
                                color: statusVisual.color,
                              ),
                              if ((s.resolvedVia ?? '').isNotEmpty) ...[
                                const SizedBox(width: 6),
                                Text(
                                  'via ${s.resolvedVia}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                              const Spacer(),
                              if ((s.resolvedAt ?? '').isNotEmpty)
                                Text(
                                  Formatters.formatIsoDate(s.resolvedAt),
                                  style: theme.textTheme.bodySmall,
                                ),
                            ],
                          ),
                          if (s.resolver != null) ...[
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () => _openUser(
                                s.resolver!.id,
                                s.resolver!.slug,
                                s.resolver!.username,
                              ),
                              child: Text(
                                'Resolved by ${s.resolver!.username}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                          if ((s.resolutionNote ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              s.resolutionNote!.trim(),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.35,
                              ),
                            ),
                          ],
                          if ((s.acceptedName ?? '').isNotEmpty ||
                              (s.acceptedDescription ?? '').isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Accepted: ${s.acceptedName ?? s.acceptedDescription ?? ''}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: statusVisual.color,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                if (s.review != null || s.reviews.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Card(
                    key: const Key('taxonomy_reviews_section'),
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Moderator Reviews (${s.reviews.length})',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (s.review != null) ...[
                            const SizedBox(height: 10),
                            TaxonomyQuorumBar(review: s.review!),
                          ],
                          if (s.reviews.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            ...s.reviews.map((r) {
                              final isApprove =
                                  r.verdict.toLowerCase() == 'approve';
                              final vColor = isApprove
                                  ? Colors.greenAccent
                                  : Colors.redAccent;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    GestureDetector(
                                      onTap: () => _openUser(
                                        r.reviewer.id,
                                        r.reviewer.slug,
                                        r.reviewer.username,
                                      ),
                                      child: ClipOval(
                                        child: SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CdnImage(
                                            directUrl:
                                                r.reviewer.avatarUrl ?? '',
                                            width: 24,
                                            height: 24,
                                            memCacheWidth: 80,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                r.reviewer.username,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 12.5,
                                                ),
                                              ),
                                              CommunityPill(
                                                label: r.verdict.toUpperCase(),
                                                color: vColor,
                                              ),
                                              if (r.counted)
                                                const CommunityPill(
                                                  label: 'COUNTED',
                                                  color: Colors.lightBlueAccent,
                                                ),
                                              Text(
                                                Formatters.relativeIsoTime(
                                                  r.updatedAt ?? r.createdAt,
                                                ),
                                                style: theme
                                                    .textTheme.labelSmall
                                                    ?.copyWith(
                                                  color: scheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if ((r.note ?? '')
                                              .trim()
                                              .isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              r.note!.trim(),
                                              style: theme.textTheme.bodySmall,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  key: const Key('taxonomy_examples_section'),
                  children: [
                    Expanded(
                      child: Text(
                        'Examples (${s.exampleCount})',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (auth.isUserToken && !s.examplesLocked)
                      TextButton.icon(
                        onPressed: _addExampleDialog,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add'),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                examplesAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const Text('Could not load examples'),
                  data: (ex) {
                    if (ex.result.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text('No examples attached yet.'),
                      );
                    }
                    return Column(
                      children: ex.result.map((e) {
                        return Card(
                          key: ValueKey('taxonomy_example_${e.gallery.id}'),
                          margin: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => GalleryDetailScreen(
                                  galleryId: e.gallery.id,
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 64,
                                        height: 90,
                                        child: CdnImage(
                                          relativePath: e.gallery.thumbnail,
                                          isThumb: true,
                                          memCacheWidth: 220,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              e.gallery.englishTitle,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${e.gallery.numPages}p • ♥ ${Formatters.compactNumber(e.gallery.numFavorites)}',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                            if ((e.note ?? '')
                                                .trim()
                                                .isNotEmpty) ...[
                                              const SizedBox(height: 5),
                                              Text(
                                                e.note!.trim(),
                                                style:
                                                    theme.textTheme.bodySmall,
                                              ),
                                            ],
                                            const SizedBox(height: 6),
                                            Text(
                                              'Added by ${e.addedBy.username} • ${Formatters.relativeIsoTime(e.createdAt)}',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (e.pages.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      height: 82,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: e.pages.length,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(width: 6),
                                        itemBuilder: (_, idx) {
                                          final p = e.pages[idx];
                                          return SizedBox(
                                            width: 58,
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                CdnImage(
                                                  relativePath: p.thumbnail,
                                                  isThumb: true,
                                                  memCacheWidth: 160,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                Positioned(
                                                  right: 3,
                                                  bottom: 3,
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 4,
                                                      vertical: 1,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black
                                                          .withValues(
                                                        alpha: 0.72,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        4,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      'p${p.number}',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 9.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 10),
                editsAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (edits) {
                    if (edits.isEmpty) return const SizedBox.shrink();
                    return Card(
                      key: const Key('taxonomy_edits_section'),
                      margin: const EdgeInsets.only(bottom: 14),
                      child: ExpansionTile(
                        leading: const Icon(Icons.history, size: 20),
                        title: Text(
                          'Edit History (${edits.length})',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        childrenPadding:
                            const EdgeInsets.fromLTRB(14, 0, 14, 12),
                        children: edits.map((edit) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    ClipOval(
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CdnImage(
                                          directUrl:
                                              edit.editor.avatarUrl ?? '',
                                          width: 20,
                                          height: 20,
                                          memCacheWidth: 64,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '${edit.editor.username} • ${Formatters.relativeIsoTime(edit.createdAt)}',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if ((edit.summary ?? '').trim().isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    edit.summary!.trim(),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                                ...edit.changes.map(
                                  (ch) => Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      '${ch.field}: ${ch.oldValue ?? '(none)'} → ${ch.newValue ?? '(none)'}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
                Text(
                  'Comments (${s.commentCount})',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (auth.isUserToken && !s.commentsLocked && !s.commentsClosed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commentCtrl,
                            minLines: 1,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              hintText: 'Add comment (min 10 chars)...',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: _posting ? null : _postComment,
                          icon: _posting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send),
                        ),
                      ],
                    ),
                  ),
                commentsAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const Text('Could not load comments'),
                  data: (res) {
                    if (res.result.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text('No comments yet.'),
                      );
                    }
                    return Column(
                      children: [
                        ...res.result.map((c) {
                          return Card(
                            key: ValueKey('taxonomy_comment_${c.id}'),
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      GestureDetector(
                                        onTap: () => _openUser(
                                          c.author.id,
                                          c.author.slug,
                                          c.author.username,
                                        ),
                                        child: ClipOval(
                                          child: SizedBox(
                                            width: 34,
                                            height: 34,
                                            child: CdnImage(
                                              directUrl:
                                                  c.author.avatarUrl ?? '',
                                              width: 34,
                                              height: 34,
                                              memCacheWidth: 120,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                GestureDetector(
                                                  onTap: () => _openUser(
                                                    c.author.id,
                                                    c.author.slug,
                                                    c.author.username,
                                                  ),
                                                  child: Text(
                                                    c.author.username,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 13.5,
                                                    ),
                                                  ),
                                                ),
                                                if (c.author.isSuperuser ||
                                                    c.author.isStaff ||
                                                    c.author.roles.isNotEmpty)
                                                  UserRoleBadges(
                                                    isSuperuser:
                                                        c.author.isSuperuser,
                                                    isStaff: c.author.isStaff,
                                                    roles: c.author.roles,
                                                    compact: true,
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              Formatters.relativeIsoTime(
                                                c.createdAt,
                                              ),
                                              style: theme.textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (auth.isUserToken || c.canDelete)
                                        PopupMenuButton<String>(
                                          onSelected: (val) async {
                                            if (val == 'delete') {
                                              await ref
                                                  .read(communityApiProvider)
                                                  .deleteTaxonomyComment(
                                                    widget.suggestionId,
                                                    c.id,
                                                  );
                                              ref.invalidate(
                                                taxonomyCommentsPageProvider(
                                                  commentsQuery,
                                                ),
                                              );
                                            } else if (val == 'flag') {
                                              await _flagComment(c);
                                            }
                                          },
                                          itemBuilder: (_) => [
                                            if (c.canDelete)
                                              const PopupMenuItem(
                                                value: 'delete',
                                                child: Text('Delete'),
                                              ),
                                            if (auth.isUserToken)
                                              const PopupMenuItem(
                                                value: 'flag',
                                                child: Text('Report'),
                                              ),
                                          ],
                                        ),
                                    ],
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Text(
                                      c.body,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(height: 1.38),
                                    ),
                                  ),
                                  if (c.linkPreviews.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: c.linkPreviews.map((lp) {
                                        final label = lp.suggestionTitle ??
                                            lp.galleryTitle ??
                                            lp.matched;
                                        return ActionChip(
                                          avatar: Icon(
                                            lp.galleryId != null
                                                ? Icons.menu_book_outlined
                                                : Icons.ballot_outlined,
                                            size: 14,
                                          ),
                                          label: Text(
                                            label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style:
                                                const TextStyle(fontSize: 11.5),
                                          ),
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () {
                                            if (lp.suggestionId != null) {
                                              Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      TaxonomyDetailScreen(
                                                    suggestionId:
                                                        lp.suggestionId!,
                                                  ),
                                                ),
                                              );
                                            } else if (lp.galleryId != null) {
                                              Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      GalleryDetailScreen(
                                                    galleryId: lp.galleryId!,
                                                  ),
                                                ),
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
                          );
                        }),
                        if ((res.numPages ?? 1) > 1)
                          PaginationBar(
                            page: _commentPage,
                            numPages: res.numPages ?? 1,
                            isLoading: commentsAsync.isLoading,
                            onPageSelected: (p) =>
                                setState(() => _commentPage = p),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
