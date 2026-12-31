import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/tag_style.dart';
import '../../../data/models/community.dart';
import '../../../data/models/tag.dart';
import '../../../providers/community_providers.dart';
import '../../../providers/core_providers.dart';
import '../../widgets/cdn_image.dart';
import '../../widgets/user_role_badges.dart';
import '../account/public_user_screen.dart';
import '../tag_detail_screen.dart';
import 'taxonomy_detail_screen.dart';

typedef TaxonomyActionVisual = ({Color color, IconData icon, String label});

TaxonomyActionVisual taxonomyActionStyle(String action) {
  switch (action.toLowerCase()) {
    case 'create':
      return (
        color: Colors.greenAccent,
        icon: Icons.add_circle_outline,
        label: 'CREATE',
      );
    case 'rename':
      return (
        color: Colors.lightBlueAccent,
        icon: Icons.drive_file_rename_outline,
        label: 'RENAME',
      );
    case 'merge':
      return (
        color: Colors.purpleAccent,
        icon: Icons.merge_type,
        label: 'MERGE',
      );
    case 'describe':
      return (
        color: Colors.tealAccent,
        icon: Icons.description_outlined,
        label: 'DESCRIBE',
      );
    case 'link':
      return (
        color: Colors.orangeAccent,
        icon: Icons.link,
        label: 'LINK',
      );
    default:
      return (
        color: Colors.grey,
        icon: Icons.ballot_outlined,
        label: action.toUpperCase(),
      );
  }
}

({Color color, String label}) taxonomyStatusStyle(String status) {
  switch (status.toLowerCase()) {
    case 'accepted':
      return (color: Colors.greenAccent, label: 'ACCEPTED');
    case 'rejected':
      return (color: Colors.redAccent, label: 'REJECTED');
    case 'withdrawn':
      return (color: Colors.grey, label: 'WITHDRAWN');
    default:
      return (color: Colors.amberAccent, label: 'PENDING');
  }
}

class CommunityPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const CommunityPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11.5, color: color),
            const SizedBox(width: 3.5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class TaxonomyQuorumBar extends StatelessWidget {
  final TaxonomyReviewSummary review;

  const TaxonomyQuorumBar({super.key, required this.review});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final quorum = review.quorum > 0 ? review.quorum : 3;
    final approvalRatio = (review.approvals / quorum).clamp(0.0, 1.0);
    final isRejectHeavy = review.rejections > review.approvals;
    final barColor = isRejectHeavy ? Colors.redAccent : Colors.greenAccent;
    final ratio = isRejectHeavy
        ? (review.rejections / quorum).clamp(0.0, 1.0)
        : approvalRatio;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.verified_outlined,
              size: 13,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              'Review quorum: ${review.approvals}/$quorum approved',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            if (review.rejections > 0) ...[
              const SizedBox(width: 6),
              Text(
                '• ${review.rejections} rejected',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Colors.redAccent,
                    ),
              ),
            ],
            const Spacer(),
            if (review.held)
              const CommunityPill(
                label: 'HELD',
                color: Colors.amberAccent,
                icon: Icons.pause_circle_outline,
              ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 5,
            backgroundColor: scheme.surfaceContainerHighest,
            color: barColor,
          ),
        ),
      ],
    );
  }
}

class TaxonomyTagPill extends StatelessWidget {
  final TaxonomySuggestionTag tag;
  final bool clickable;

  const TaxonomyTagPill({
    super.key,
    required this.tag,
    this.clickable = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = tagTypeColor(context, tag.type);
    final canOpen = clickable && tag.id != null && tag.slug.isNotEmpty;

    return InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: canOpen
          ? () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TagDetailScreen(
                    tagId: tag.id!,
                    tagType: tag.type,
                    tagSlug: tag.slug,
                    initialName: tag.name,
                  ),
                ),
              )
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(tagTypeIcon(tag.type), size: 12, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                '${tag.type}:${tag.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            if (tag.count != null) ...[
              const SizedBox(width: 5),
              Text(
                Formatters.compactNumber(tag.count!),
                style: TextStyle(
                  fontSize: 10.5,
                  color: color.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class TaxonomyDiffPreview extends StatelessWidget {
  final TaxonomySuggestion suggestion;
  final bool clickableTags;
  final int maxDescriptionLines;

  const TaxonomyDiffPreview({
    super.key,
    required this.suggestion,
    this.clickableTags = true,
    this.maxDescriptionLines = 3,
  });

  @override
  Widget build(BuildContext context) {
    final s = suggestion;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    switch (s.action) {
      case 'rename':
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (s.targetTag != null)
              TaxonomyTagPill(tag: s.targetTag!, clickable: clickableTags),
            Icon(Icons.arrow_forward, size: 16, color: scheme.onSurfaceVariant),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: Colors.lightBlueAccent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: Colors.lightBlueAccent.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                '${s.newType ?? s.targetTag?.type ?? 'tag'}:${s.newName ?? ''}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.lightBlueAccent,
                ),
              ),
            ),
          ],
        );

      case 'merge':
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (s.targetTag != null)
              TaxonomyTagPill(tag: s.targetTag!, clickable: clickableTags),
            Icon(Icons.arrow_forward, size: 16, color: scheme.onSurfaceVariant),
            if (s.mergeIntoTag != null)
              TaxonomyTagPill(tag: s.mergeIntoTag!, clickable: clickableTags),
          ],
        );

      case 'create':
        final createTag = TaxonomySuggestionTag(
          type: s.newType ?? 'tag',
          name: s.newName ?? '',
          slug: '',
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TaxonomyTagPill(tag: createTag, clickable: false),
            if ((s.newDescription ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                s.newDescription!.trim(),
                maxLines: maxDescriptionLines,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
              ),
            ],
          ],
        );

      case 'describe':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (s.targetTag != null)
              TaxonomyTagPill(tag: s.targetTag!, clickable: clickableTags),
            if ((s.newDescription ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(8),
                  border: Border(
                    left: BorderSide(
                      color: Colors.tealAccent.withValues(alpha: 0.8),
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  s.newDescription!.trim(),
                  maxLines: maxDescriptionLines,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                ),
              ),
            ],
          ],
        );

      case 'link':
        final link = s.link;
        final op = (s.linkOp ?? 'add').toUpperCase();
        final opColor =
            op == 'REMOVE' ? Colors.redAccent : Colors.orangeAccent;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (s.targetTag != null)
                  TaxonomyTagPill(tag: s.targetTag!, clickable: clickableTags),
                CommunityPill(label: op, color: opColor),
              ],
            ),
            if (link != null) ...[
              const SizedBox(height: 6),
              Builder(
                builder: (_) {
                  final visual = tagLinkVisual(link.service);
                  return ActionChip(
                    avatar: Icon(visual.icon, size: 15, color: visual.color),
                    label: Text(
                      formatTagLinkLabel(link),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(
                      color: visual.color.withValues(alpha: 0.45),
                    ),
                    backgroundColor: visual.color.withValues(alpha: 0.1),
                    onPressed: () {
                      final uri = Uri.tryParse(link.url);
                      if (uri != null) {
                        launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    },
                  );
                },
              ),
            ],
          ],
        );

      default:
        return Text(
          s.displayTitle,
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        );
    }
  }
}

class TaxonomyStatsCard extends StatefulWidget {
  final TaxonomySuggestionStats stats;

  const TaxonomyStatsCard({super.key, required this.stats});

  @override
  State<TaxonomyStatsCard> createState() => _TaxonomyStatsCardState();
}

class _TaxonomyStatsCardState extends State<TaxonomyStatsCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.stats;
    final theme = Theme.of(context);
    final fmt = NumberFormat.decimalPattern();

    return Card(
      key: const Key('taxonomy_stats_card'),
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _expanded = !_expanded),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _MiniStat('Pending', fmt.format(s.pending), Colors.amberAccent),
                  _MiniStat(
                    'Trending',
                    fmt.format(s.trendingCount),
                    Colors.orangeAccent,
                  ),
                  _MiniStat(
                    'Active',
                    fmt.format(s.activeCount),
                    Colors.lightBlueAccent,
                  ),
                  _MiniStat(
                    'Held',
                    fmt.format(s.heldCount),
                    Colors.purpleAccent,
                  ),
                  _MiniStat(
                    'Acc 7d',
                    fmt.format(s.accepted7d),
                    Colors.greenAccent,
                  ),
                ],
              ),
              if (_expanded) ...[
                const Divider(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    CommunityPill(
                      label: 'Created 30d: ${fmt.format(s.created30d)}',
                      color: Colors.greenAccent,
                    ),
                    CommunityPill(
                      label: 'Renamed 30d: ${fmt.format(s.renamed30d)}',
                      color: Colors.lightBlueAccent,
                    ),
                    CommunityPill(
                      label: 'Merged 30d: ${fmt.format(s.merged30d)}',
                      color: Colors.purpleAccent,
                    ),
                    CommunityPill(
                      label: 'Described 30d: ${fmt.format(s.described30d)}',
                      color: Colors.tealAccent,
                    ),
                    CommunityPill(
                      label: 'Accepted 30d: ${fmt.format(s.accepted30d)}',
                      color: Colors.greenAccent,
                    ),
                    CommunityPill(
                      label: 'Rejected: ${fmt.format(s.rejectedTotal)}',
                      color: Colors.redAccent,
                    ),
                    CommunityPill(
                      label: 'Withdrawn: ${fmt.format(s.withdrawnTotal)}',
                      color: Colors.grey,
                    ),
                  ],
                ),
                if (s.recentAccepted.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Recently Accepted',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: s.recentAccepted.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (_, i) {
                        final item = s.recentAccepted[i];
                        final visual = taxonomyActionStyle(item.action);
                        return ActionChip(
                          avatar: Icon(
                            visual.icon,
                            size: 14,
                            color: visual.color,
                          ),
                          label: Text(
                            item.displayTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  TaxonomyDetailScreen(suggestionId: item.id),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
              Align(
                alignment: Alignment.center,
                child: Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 10),
        ),
      ],
    );
  }
}

class TaxonomyCard extends StatelessWidget {
  final TaxonomySuggestion suggestion;
  final bool canVote;
  final void Function(int vote)? onVote;
  final VoidCallback onTap;

  const TaxonomyCard({
    super.key,
    required this.suggestion,
    required this.canVote,
    this.onVote,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = suggestion;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final actionVisual = taxonomyActionStyle(s.action);
    final statusVisual = taxonomyStatusStyle(s.status);
    final isLocked = s.votesLocked || s.commentsLocked || s.examplesLocked;

    void openProposer() {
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
    }

    return Card(
      key: ValueKey('taxonomy_card_${s.id}'),
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  CommunityPill(
                    label: actionVisual.label,
                    color: actionVisual.color,
                    icon: actionVisual.icon,
                  ),
                  if (s.status != 'pending')
                    CommunityPill(
                      label: statusVisual.label,
                      color: statusVisual.color,
                    )
                  else if ((s.tier ?? '').isNotEmpty)
                    CommunityPill(
                      label: s.tier!.toUpperCase(),
                      color: s.tier == 'trending'
                          ? Colors.orangeAccent
                          : s.tier == 'active'
                              ? Colors.lightBlueAccent
                              : scheme.onSurfaceVariant,
                    ),
                  if (isLocked)
                    Icon(
                      Icons.lock_outline,
                      size: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TaxonomyDiffPreview(
                suggestion: s,
                maxDescriptionLines: 2,
              ),
              if ((s.proposerNote ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  s.proposerNote!.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                    height: 1.3,
                  ),
                ),
              ],
              if (s.review != null) ...[
                const SizedBox(height: 10),
                TaxonomyQuorumBar(review: s.review!),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  GestureDetector(
                    onTap: openProposer,
                    child: ClipOval(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CdnImage(
                          directUrl: s.proposer.avatarUrl ?? '',
                          width: 22,
                          height: 22,
                          memCacheWidth: 80,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: GestureDetector(
                      onTap: openProposer,
                      child: Text(
                        '${s.proposer.username} • ${Formatters.relativeIsoTime(s.createdAt)}${(s.editedAt ?? '').isNotEmpty ? ' (edited)' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  _MetricChip(
                    icon: Icons.thumbs_up_down_outlined,
                    text: s.score >= 0 ? '+${s.score}' : '${s.score}',
                    color: s.score > 0
                        ? Colors.greenAccent
                        : s.score < 0
                            ? Colors.redAccent
                            : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  _MetricChip(
                    icon: Icons.chat_bubble_outline,
                    text: '${s.commentCount}',
                    color: scheme.onSurfaceVariant,
                  ),
                  if (s.exampleCount > 0) ...[
                    const SizedBox(width: 6),
                    _MetricChip(
                      icon: Icons.collections_outlined,
                      text: '${s.exampleCount}',
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              if (canVote && !s.votesLocked && onVote != null) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${s.voterCount} voters',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      iconSize: 18,
                      icon: Icon(
                        Icons.thumb_up_outlined,
                        color: s.myVote == 1 ? scheme.primary : null,
                      ),
                      onPressed: () => onVote!(s.myVote == 1 ? 0 : 1),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      iconSize: 18,
                      icon: Icon(
                        Icons.thumb_down_outlined,
                        color: s.myVote == -1 ? Colors.redAccent : null,
                      ),
                      onPressed: () => onVote!(s.myVote == -1 ? 0 : -1),
                    ),
                  ],
                ),
              ],
              if (s.recentComments.isNotEmpty) ...[
                const Divider(height: 16),
                ...s.recentComments.take(2).map((c) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipOval(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CdnImage(
                              directUrl: c.author.avatarUrl ?? '',
                              width: 18,
                              height: 18,
                              memCacheWidth: 64,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 4,
                                runSpacing: 2,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    c.author.username,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (c.author.isSuperuser ||
                                      c.author.isStaff ||
                                      c.author.roles.isNotEmpty)
                                    UserRoleBadges(
                                      isSuperuser: c.author.isSuperuser,
                                      isStaff: c.author.isStaff,
                                      roles: c.author.roles,
                                      compact: true,
                                    ),
                                  Text(
                                    Formatters.relativeIsoTime(c.createdAt),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontSize: 10,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                c.body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11.5,
                                  height: 1.25,
                                ),
                              ),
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
    );
  }
}

class _MetricChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _MetricChip({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

class TaxonomyProposalSheet extends ConsumerStatefulWidget {
  const TaxonomyProposalSheet({super.key});

  @override
  ConsumerState<TaxonomyProposalSheet> createState() =>
      _TaxonomyProposalSheetState();
}

class _TaxonomyProposalSheetState extends ConsumerState<TaxonomyProposalSheet> {
  String _action = 'describe';
  String _newType = 'tag';
  String _linkOp = 'add';
  final _targetSearchCtrl = TextEditingController();
  final _mergeSearchCtrl = TextEditingController();
  final _newNameCtrl = TextEditingController();
  final _newDescCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _linkUrlCtrl = TextEditingController();
  Timer? _targetDebounce;
  Timer? _mergeDebounce;
  TagModel? _targetTag;
  TagModel? _mergeIntoTag;
  List<TagModel> _targetResults = const [];
  List<TagModel> _mergeResults = const [];
  bool _submitting = false;

  @override
  void dispose() {
    _targetDebounce?.cancel();
    _mergeDebounce?.cancel();
    _targetSearchCtrl.dispose();
    _mergeSearchCtrl.dispose();
    _newNameCtrl.dispose();
    _newDescCtrl.dispose();
    _noteCtrl.dispose();
    _linkUrlCtrl.dispose();
    super.dispose();
  }

  void _searchTags(String query, {required bool isMerge}) {
    final trimmed = query.trim();
    if (isMerge) {
      _mergeDebounce?.cancel();
      if (trimmed.length < 2) {
        setState(() => _mergeResults = const []);
        return;
      }
      _mergeDebounce = Timer(const Duration(milliseconds: 300), () async {
        try {
          final list = await ref
              .read(tagApiProvider)
              .searchTags(query: trimmed, limit: 8);
          if (mounted) setState(() => _mergeResults = list);
        } catch (_) {}
      });
    } else {
      _targetDebounce?.cancel();
      if (trimmed.length < 2) {
        setState(() => _targetResults = const []);
        return;
      }
      _targetDebounce = Timer(const Duration(milliseconds: 300), () async {
        try {
          final list = await ref
              .read(tagApiProvider)
              .searchTags(query: trimmed, limit: 8);
          if (mounted) setState(() => _targetResults = list);
        } catch (_) {}
      });
    }
  }

  Future<void> _submit() async {
    if (_action != 'create' && _targetTag == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a target tag')),
      );
      return;
    }
    if (_action == 'merge' && _mergeIntoTag == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a destination tag')),
      );
      return;
    }
    if ((_action == 'create' || _action == 'rename') &&
        _newNameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a tag name')),
      );
      return;
    }
    if (_action == 'describe' && _newDescCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a description')),
      );
      return;
    }
    if (_action == 'link' && _linkUrlCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a link URL')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final created =
          await ref.read(communityApiProvider).createTaxonomySuggestion(
                action: _action,
                targetTagId: _targetTag?.id,
                mergeIntoTagId: _mergeIntoTag?.id,
                newName: _newNameCtrl.text.trim(),
                newType: _action == 'create' ? _newType : null,
                newDescription: _newDescCtrl.text.trim(),
                proposerNote: _noteCtrl.text.trim(),
                linkUrl: _linkUrlCtrl.text.trim(),
                linkOp: _action == 'link' ? _linkOp : null,
              );
      if (mounted) {
        Navigator.pop(context, created);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submit proposal failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final linkServices = _action == 'link'
        ? ref.watch(taxonomyLinkServicesProvider).valueOrNull
        : null;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'New Taxonomy Proposal',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: ['create', 'rename', 'merge', 'describe', 'link']
                  .map((a) {
                final visual = taxonomyActionStyle(a);
                return ChoiceChip(
                  avatar: Icon(visual.icon, size: 14, color: visual.color),
                  label: Text(visual.label),
                  selected: _action == a,
                  selectedColor: visual.color.withValues(alpha: 0.2),
                  onSelected: (_) => setState(() => _action = a),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            if (_action != 'create') ...[
              TextField(
                controller: _targetSearchCtrl,
                onChanged: (v) => _searchTags(v, isMerge: false),
                decoration: InputDecoration(
                  labelText: _targetTag != null
                      ? 'Target: ${_targetTag!.type}:${_targetTag!.name}'
                      : 'Search target tag',
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
              if (_targetResults.isNotEmpty)
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    padding: const EdgeInsets.only(top: 6),
                    scrollDirection: Axis.horizontal,
                    itemCount: _targetResults.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, i) {
                      final t = _targetResults[i];
                      return ActionChip(
                        label: Text('${t.type}:${t.name}'),
                        onPressed: () {
                          setState(() {
                            _targetTag = t;
                            _targetSearchCtrl.text = '${t.type}:${t.name}';
                            _targetResults = const [];
                          });
                        },
                      );
                    },
                  ),
                ),
              const SizedBox(height: 10),
            ],
            if (_action == 'merge') ...[
              TextField(
                controller: _mergeSearchCtrl,
                onChanged: (v) => _searchTags(v, isMerge: true),
                decoration: InputDecoration(
                  labelText: _mergeIntoTag != null
                      ? 'Merge into: ${_mergeIntoTag!.type}:${_mergeIntoTag!.name}'
                      : 'Search destination tag',
                  prefixIcon: const Icon(Icons.merge_type),
                ),
              ),
              if (_mergeResults.isNotEmpty)
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    padding: const EdgeInsets.only(top: 6),
                    scrollDirection: Axis.horizontal,
                    itemCount: _mergeResults.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, i) {
                      final t = _mergeResults[i];
                      return ActionChip(
                        label: Text('${t.type}:${t.name}'),
                        onPressed: () {
                          setState(() {
                            _mergeIntoTag = t;
                            _mergeSearchCtrl.text = '${t.type}:${t.name}';
                            _mergeResults = const [];
                          });
                        },
                      );
                    },
                  ),
                ),
              const SizedBox(height: 10),
            ],
            if (_action == 'create') ...[
              DropdownButtonFormField<String>(
                initialValue: _newType,
                decoration: const InputDecoration(labelText: 'Tag Type'),
                items: ApiConstants.tagTypes
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setState(() => _newType = v ?? 'tag'),
              ),
              const SizedBox(height: 10),
            ],
            if (_action == 'create' || _action == 'rename') ...[
              TextField(
                controller: _newNameCtrl,
                decoration: const InputDecoration(labelText: 'New Tag Name'),
              ),
              const SizedBox(height: 10),
            ],
            if (_action == 'create' || _action == 'describe') ...[
              TextField(
                controller: _newDescCtrl,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 10),
            ],
            if (_action == 'link') ...[
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'add', label: Text('Add Link')),
                  ButtonSegment(value: 'remove', label: Text('Remove Link')),
                ],
                selected: {_linkOp},
                onSelectionChanged: (s) =>
                    setState(() => _linkOp = s.first),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _linkUrlCtrl,
                decoration: const InputDecoration(
                  labelText: 'External Link URL',
                  hintText: 'https://...',
                ),
              ),
              if (linkServices != null &&
                  (linkServices.mastodonInstances.isNotEmpty ||
                      linkServices.misskeyInstances.isNotEmpty))
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Supported Fediverse: ${[
                      ...linkServices.mastodonInstances,
                      ...linkServices.misskeyInstances,
                    ].join(', ')}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _noteCtrl,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Proposer Note (optional)',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Submit Proposal'),
            ),
          ],
        ),
      ),
    );
  }
}

class CommunityListSkeleton extends StatefulWidget {
  final int itemCount;

  const CommunityListSkeleton({super.key, this.itemCount = 6});

  @override
  State<CommunityListSkeleton> createState() => _CommunityListSkeletonState();
}

class _CommunityListSkeletonState extends State<CommunityListSkeleton>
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
          padding: const EdgeInsets.all(12),
          itemCount: widget.itemCount,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, _) => Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 110,
                    height: 18,
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    height: 14,
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FractionallySizedBox(
                    widthFactor: 0.72,
                    child: Container(
                      height: 12,
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    height: 6,
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(4),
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
