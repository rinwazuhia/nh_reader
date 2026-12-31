import 'gallery.dart';
import 'tag.dart';

class GallerySuggestionRef {
  final String id;
  final int score;
  final int voterCount;
  final int? myVote;

  const GallerySuggestionRef({
    required this.id,
    required this.score,
    required this.voterCount,
    this.myVote,
  });

  factory GallerySuggestionRef.fromJson(Map<String, dynamic> json) {
    return GallerySuggestionRef(
      id: json['id']?.toString() ?? '',
      score: (json['score'] as num?)?.toInt() ?? 0,
      voterCount: (json['voter_count'] as num?)?.toInt() ?? 0,
      myVote: (json['my_vote'] as num?)?.toInt(),
    );
  }
}

class SuggestionProposer {
  final int id;
  final String username;
  final String? slug;
  final String? avatarUrl;

  const SuggestionProposer({
    required this.id,
    required this.username,
    this.slug,
    this.avatarUrl,
  });

  factory SuggestionProposer.fromJson(Map<String, dynamic> json) {
    return SuggestionProposer(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String? ?? '',
      slug: json['slug'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}

class SuggestionTag {
  final int id;
  final String type;
  final String name;
  final String slug;
  final String url;
  final String? description;

  const SuggestionTag({
    required this.id,
    required this.type,
    required this.name,
    required this.slug,
    required this.url,
    this.description,
  });

  factory SuggestionTag.fromJson(Map<String, dynamic> json) {
    return SuggestionTag(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: json['type'] as String? ?? 'tag',
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      url: json['url'] as String? ?? '',
      description: json['description'] as String?,
    );
  }
}

class SuggestionModel {
  final String id;
  final int galleryId;
  final SuggestionTag tag;
  final String action;
  final String status;
  final int? score;
  final int voterCount;
  final SuggestionProposer proposer;
  final String createdAt;
  final int? myVote;
  final String? tier;

  const SuggestionModel({
    required this.id,
    required this.galleryId,
    required this.tag,
    required this.action,
    required this.status,
    this.score,
    required this.voterCount,
    required this.proposer,
    required this.createdAt,
    this.myVote,
    this.tier,
  });

  factory SuggestionModel.fromJson(Map<String, dynamic> json) {
    return SuggestionModel(
      id: json['id']?.toString() ?? '',
      galleryId: (json['gallery_id'] as num?)?.toInt() ?? 0,
      tag: SuggestionTag.fromJson(
        (json['tag'] as Map<String, dynamic>?) ?? const {},
      ),
      action: json['action'] as String? ?? 'add',
      status: json['status'] as String? ?? 'pending',
      score: (json['score'] as num?)?.toInt(),
      voterCount: (json['voter_count'] as num?)?.toInt() ?? 0,
      proposer: SuggestionProposer.fromJson(
        (json['proposer'] as Map<String, dynamic>?) ?? const {},
      ),
      createdAt: json['created_at'] as String? ?? '',
      myVote: (json['my_vote'] as num?)?.toInt(),
      tier: json['tier'] as String?,
    );
  }
}

class SuggestionTierCounts {
  final int trending;
  final int active;
  final int declined;
  final int hidden;

  const SuggestionTierCounts({
    this.trending = 0,
    this.active = 0,
    this.declined = 0,
    this.hidden = 0,
  });

  factory SuggestionTierCounts.fromJson(Map<String, dynamic> json) {
    return SuggestionTierCounts(
      trending: (json['trending'] as num?)?.toInt() ?? 0,
      active: (json['active'] as num?)?.toInt() ?? 0,
      declined: (json['declined'] as num?)?.toInt() ?? 0,
      hidden: (json['hidden'] as num?)?.toInt() ?? 0,
    );
  }
}

class GallerySuggestionsBundle {
  final List<SuggestionModel> trending;
  final List<SuggestionModel> active;
  final List<SuggestionModel> mine;
  final SuggestionTierCounts counts;

  const GallerySuggestionsBundle({
    required this.trending,
    required this.active,
    this.mine = const [],
    required this.counts,
  });

  factory GallerySuggestionsBundle.fromJson(Map<String, dynamic> json) {
    List<SuggestionModel> parseList(dynamic raw) =>
        ((raw as List<dynamic>?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(SuggestionModel.fromJson)
            .toList();

    return GallerySuggestionsBundle(
      trending: parseList(json['trending']),
      active: parseList(json['active']),
      mine: parseList(json['mine']),
      counts: SuggestionTierCounts.fromJson(
        (json['counts'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class BacklogGallery {
  final int id;
  final String mediaId;
  final String thumbnail;
  final int thumbnailWidth;
  final int thumbnailHeight;
  final String englishTitle;
  final String? japaneseTitle;
  final int numPages;
  final int numFavorites;
  final int uploadDate;
  final int ageDays;
  final List<TagModel> tags;

  const BacklogGallery({
    required this.id,
    required this.mediaId,
    required this.thumbnail,
    required this.thumbnailWidth,
    required this.thumbnailHeight,
    required this.englishTitle,
    this.japaneseTitle,
    required this.numPages,
    required this.numFavorites,
    required this.uploadDate,
    required this.ageDays,
    this.tags = const [],
  });

  factory BacklogGallery.fromJson(Map<String, dynamic> json) {
    return BacklogGallery(
      id: (json['id'] as num?)?.toInt() ?? 0,
      mediaId: json['media_id']?.toString() ?? '',
      thumbnail: json['thumbnail'] as String? ?? '',
      thumbnailWidth: (json['thumbnail_width'] as num?)?.toInt() ?? 250,
      thumbnailHeight: (json['thumbnail_height'] as num?)?.toInt() ?? 350,
      englishTitle: json['english_title'] as String? ?? '',
      japaneseTitle: json['japanese_title'] as String?,
      numPages: (json['num_pages'] as num?)?.toInt() ?? 0,
      numFavorites: (json['num_favorites'] as num?)?.toInt() ?? 0,
      uploadDate: (json['upload_date'] as num?)?.toInt() ?? 0,
      ageDays: (json['age_days'] as num?)?.toInt() ?? 0,
      tags: ((json['tags'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TagModel.fromJson)
          .toList(),
    );
  }
}

class BacklogRow {
  final SuggestionModel suggestion;
  final BacklogGallery gallery;

  const BacklogRow({required this.suggestion, required this.gallery});

  factory BacklogRow.fromJson(Map<String, dynamic> json) {
    return BacklogRow(
      suggestion: SuggestionModel.fromJson(
        (json['suggestion'] as Map<String, dynamic>?) ?? const {},
      ),
      gallery: BacklogGallery.fromJson(
        (json['gallery'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class BacklogListResponse {
  final List<BacklogRow> result;
  final bool hasMore;
  final int? numPages;
  final int? total;

  const BacklogListResponse({
    required this.result,
    this.hasMore = false,
    this.numPages,
    this.total,
  });

  factory BacklogListResponse.fromJson(Map<String, dynamic> json) {
    return BacklogListResponse(
      result: ((json['result'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(BacklogRow.fromJson)
          .toList(),
      hasMore: json['has_more'] as bool? ?? false,
      numPages: (json['num_pages'] as num?)?.toInt(),
      total: (json['total'] as num?)?.toInt(),
    );
  }
}

class NewTagIndexEntry {
  final TagModel tag;
  final int createdAt;
  final int pendingGtsCount;

  const NewTagIndexEntry({
    required this.tag,
    required this.createdAt,
    required this.pendingGtsCount,
  });

  factory NewTagIndexEntry.fromJson(Map<String, dynamic> json) {
    return NewTagIndexEntry(
      tag: TagModel.fromJson(
        (json['tag'] as Map<String, dynamic>?) ?? const {},
      ),
      createdAt: (json['created_at'] as num?)?.toInt() ?? 0,
      pendingGtsCount: (json['pending_gts_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class NewTagIndexResponse {
  final List<NewTagIndexEntry> result;

  const NewTagIndexResponse({required this.result});

  factory NewTagIndexResponse.fromJson(Map<String, dynamic> json) {
    return NewTagIndexResponse(
      result: ((json['result'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(NewTagIndexEntry.fromJson)
          .toList(),
    );
  }
}

class TaxonomySuggestionProposer {
  final int id;
  final String username;
  final String? slug;
  final String? avatarUrl;

  const TaxonomySuggestionProposer({
    required this.id,
    required this.username,
    this.slug,
    this.avatarUrl,
  });

  factory TaxonomySuggestionProposer.fromJson(Map<String, dynamic> json) {
    return TaxonomySuggestionProposer(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String? ?? '',
      slug: json['slug'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}

class TaxonomySuggestionTag {
  final int? id;
  final String type;
  final String name;
  final String slug;
  final String? url;
  final int? count;
  final String? description;

  const TaxonomySuggestionTag({
    this.id,
    required this.type,
    required this.name,
    required this.slug,
    this.url,
    this.count,
    this.description,
  });

  factory TaxonomySuggestionTag.fromJson(Map<String, dynamic> json) {
    return TaxonomySuggestionTag(
      id: (json['id'] as num?)?.toInt(),
      type: json['type'] as String? ?? 'tag',
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      url: json['url'] as String?,
      count: (json['count'] as num?)?.toInt(),
      description: json['description'] as String?,
    );
  }
}

class TaxonomyReviewSummary {
  final int approvals;
  final int rejections;
  final int quorum;
  final bool held;
  final String? mine;

  const TaxonomyReviewSummary({
    this.approvals = 0,
    this.rejections = 0,
    this.quorum = 0,
    this.held = false,
    this.mine,
  });

  factory TaxonomyReviewSummary.fromJson(Map<String, dynamic> json) {
    return TaxonomyReviewSummary(
      approvals: (json['approvals'] as num?)?.toInt() ?? 0,
      rejections: (json['rejections'] as num?)?.toInt() ?? 0,
      quorum: (json['quorum'] as num?)?.toInt() ?? 0,
      held: json['held'] as bool? ?? false,
      mine: json['mine'] as String?,
    );
  }
}

class TaxonomyReview {
  final TaxonomySuggestionProposer reviewer;
  final String verdict;
  final String? note;
  final bool counted;
  final String createdAt;
  final String? updatedAt;

  const TaxonomyReview({
    required this.reviewer,
    required this.verdict,
    this.note,
    this.counted = false,
    required this.createdAt,
    this.updatedAt,
  });

  factory TaxonomyReview.fromJson(Map<String, dynamic> json) {
    return TaxonomyReview(
      reviewer: TaxonomySuggestionProposer.fromJson(
        (json['reviewer'] as Map<String, dynamic>?) ?? const {},
      ),
      verdict: json['verdict'] as String? ?? '',
      note: json['note'] as String?,
      counted: json['counted'] as bool? ?? false,
      createdAt: json['created_at'] as String? ?? '',
      updatedAt: json['updated_at'] as String?,
    );
  }
}

class TaxonomyLinkPreview {
  final int start;
  final int end;
  final String matched;
  final String kind;
  final String? suggestionId;
  final String? suggestionTitle;
  final int? galleryId;
  final String? galleryTitle;

  const TaxonomyLinkPreview({
    this.start = 0,
    this.end = 0,
    required this.matched,
    required this.kind,
    this.suggestionId,
    this.suggestionTitle,
    this.galleryId,
    this.galleryTitle,
  });

  factory TaxonomyLinkPreview.fromJson(Map<String, dynamic> json) {
    String? suggestionId;
    String? suggestionTitle;
    final sug = json['suggestion'];
    if (sug is Map<String, dynamic>) {
      suggestionId = sug['id']?.toString();
      final action = sug['action'] as String? ?? '';
      final target = sug['target_tag'] is Map<String, dynamic>
          ? (sug['target_tag'] as Map<String, dynamic>)['name'] as String?
          : null;
      final newName = sug['new_name'] as String?;
      final label = target ?? newName ?? suggestionId ?? '';
      suggestionTitle = action.isNotEmpty && label.isNotEmpty
          ? '${action.toUpperCase()}: $label'
          : (label.isNotEmpty ? label : null);
    }

    int? galleryId;
    String? galleryTitle;
    final gal = json['gallery'];
    if (gal is Map<String, dynamic>) {
      galleryId = (gal['id'] as num?)?.toInt();
      galleryTitle = gal['english_title'] as String? ?? gal['title'] as String?;
    }

    return TaxonomyLinkPreview(
      start: (json['start'] as num?)?.toInt() ?? 0,
      end: (json['end'] as num?)?.toInt() ?? 0,
      matched: json['matched'] as String? ?? '',
      kind: json['kind'] as String? ?? '',
      suggestionId: suggestionId,
      suggestionTitle: suggestionTitle,
      galleryId: galleryId,
      galleryTitle: galleryTitle,
    );
  }
}

class TaxonomyEditChange {
  final String field;
  final String? oldValue;
  final String? newValue;

  const TaxonomyEditChange({
    required this.field,
    this.oldValue,
    this.newValue,
  });

  factory TaxonomyEditChange.fromJson(Map<String, dynamic> json) {
    return TaxonomyEditChange(
      field: json['field'] as String? ?? '',
      oldValue: json['old_value']?.toString(),
      newValue: json['new_value']?.toString(),
    );
  }
}

class TaxonomyEditEntry {
  final String id;
  final String createdAt;
  final String? summary;
  final List<TaxonomyEditChange> changes;
  final TaxonomySuggestionProposer editor;

  const TaxonomyEditEntry({
    required this.id,
    required this.createdAt,
    this.summary,
    this.changes = const [],
    required this.editor,
  });

  factory TaxonomyEditEntry.fromJson(Map<String, dynamic> json) {
    return TaxonomyEditEntry(
      id: json['id']?.toString() ?? '',
      createdAt: json['created_at'] as String? ?? '',
      summary: json['summary'] as String?,
      changes: ((json['changes'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TaxonomyEditChange.fromJson)
          .toList(),
      editor: TaxonomySuggestionProposer.fromJson(
        (json['editor'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class TaxonomyLinkServices {
  final bool enabled;
  final List<String> mastodonInstances;
  final List<String> misskeyInstances;

  const TaxonomyLinkServices({
    this.enabled = false,
    this.mastodonInstances = const [],
    this.misskeyInstances = const [],
  });

  factory TaxonomyLinkServices.fromJson(Map<String, dynamic> json) {
    return TaxonomyLinkServices(
      enabled: json['enabled'] as bool? ?? false,
      mastodonInstances:
          ((json['mastodon_instances'] as List<dynamic>?) ?? const [])
              .map((e) => e.toString())
              .toList(),
      misskeyInstances:
          ((json['misskey_instances'] as List<dynamic>?) ?? const [])
              .map((e) => e.toString())
              .toList(),
    );
  }
}

class TaxonomySuggestion {
  final String id;
  final String action;
  final String status;
  final int score;
  final int voterCount;
  final TaxonomySuggestionProposer proposer;
  final String? proposerNote;
  final String createdAt;
  final String? editedAt;
  final String? resolvedAt;
  final String? resolutionNote;
  final String? resolvedVia;
  final TaxonomySuggestionProposer? resolver;
  final TaxonomySuggestionTag? targetTag;
  final TaxonomySuggestionTag? mergeIntoTag;
  final String? newName;
  final String? newType;
  final String? newDescription;
  final TagLink? link;
  final String? linkOp;
  final String? acceptedType;
  final String? acceptedName;
  final String? acceptedDescription;
  final TaxonomySuggestionTag? resolvedTag;
  final int? myVote;
  final String? tier;
  final int? tierPage;
  final int commentCount;
  final List<TaxonomyComment> recentComments;
  final TaxonomyReviewSummary? review;
  final List<TaxonomyReview> reviews;
  final bool commentsClosed;
  final int exampleCount;
  final bool examplesEnabled;
  final bool votesLocked;
  final bool commentsLocked;
  final bool examplesLocked;

  const TaxonomySuggestion({
    required this.id,
    required this.action,
    required this.status,
    required this.score,
    required this.voterCount,
    required this.proposer,
    this.proposerNote,
    required this.createdAt,
    this.editedAt,
    this.resolvedAt,
    this.resolutionNote,
    this.resolvedVia,
    this.resolver,
    this.targetTag,
    this.mergeIntoTag,
    this.newName,
    this.newType,
    this.newDescription,
    this.link,
    this.linkOp,
    this.acceptedType,
    this.acceptedName,
    this.acceptedDescription,
    this.resolvedTag,
    this.myVote,
    this.tier,
    this.tierPage,
    this.commentCount = 0,
    this.recentComments = const [],
    this.review,
    this.reviews = const [],
    this.commentsClosed = false,
    this.exampleCount = 0,
    this.examplesEnabled = true,
    this.votesLocked = false,
    this.commentsLocked = false,
    this.examplesLocked = false,
  });

  String get displayTitle {
    switch (action) {
      case 'create':
        return 'Create ${newType ?? 'tag'}: ${newName ?? ''}';
      case 'rename':
        return 'Rename "${targetTag?.name ?? ''}" → "${newName ?? ''}"';
      case 'merge':
        return 'Merge "${targetTag?.name ?? ''}" → "${mergeIntoTag?.name ?? ''}"';
      case 'describe':
        return 'Describe ${targetTag?.name ?? ''}';
      case 'link':
        final op = (linkOp ?? 'add').toUpperCase();
        return 'Link ($op) ${targetTag?.name ?? ''}';
      default:
        return '$action ${targetTag?.name ?? newName ?? id}';
    }
  }

  factory TaxonomySuggestion.fromJson(Map<String, dynamic> json) {
    return TaxonomySuggestion(
      id: json['id']?.toString() ?? '',
      action: json['action'] as String? ?? 'create',
      status: json['status'] as String? ?? 'pending',
      score: (json['score'] as num?)?.toInt() ?? 0,
      voterCount: (json['voter_count'] as num?)?.toInt() ?? 0,
      proposer: TaxonomySuggestionProposer.fromJson(
        (json['proposer'] as Map<String, dynamic>?) ?? const {},
      ),
      proposerNote: json['proposer_note'] as String?,
      createdAt: json['created_at'] as String? ?? '',
      editedAt: json['edited_at'] as String?,
      resolvedAt: json['resolved_at'] as String?,
      resolutionNote: json['resolution_note'] as String?,
      resolvedVia: json['resolved_via'] as String?,
      resolver: json['resolver'] is Map<String, dynamic>
          ? TaxonomySuggestionProposer.fromJson(
              json['resolver'] as Map<String, dynamic>,
            )
          : null,
      targetTag: json['target_tag'] is Map<String, dynamic>
          ? TaxonomySuggestionTag.fromJson(
              json['target_tag'] as Map<String, dynamic>)
          : null,
      mergeIntoTag: json['merge_into_tag'] is Map<String, dynamic>
          ? TaxonomySuggestionTag.fromJson(
              json['merge_into_tag'] as Map<String, dynamic>)
          : null,
      newName: json['new_name'] as String?,
      newType: json['new_type'] as String?,
      newDescription: json['new_description'] as String?,
      link: json['link'] is Map<String, dynamic>
          ? TagLink.fromJson(json['link'] as Map<String, dynamic>)
          : null,
      linkOp: json['link_op'] as String?,
      acceptedType: json['accepted_type'] as String?,
      acceptedName: json['accepted_name'] as String?,
      acceptedDescription: json['accepted_description'] as String?,
      resolvedTag: json['resolved_tag'] is Map<String, dynamic>
          ? TaxonomySuggestionTag.fromJson(
              json['resolved_tag'] as Map<String, dynamic>,
            )
          : null,
      myVote: (json['my_vote'] as num?)?.toInt(),
      tier: json['tier'] as String?,
      tierPage: (json['tier_page'] as num?)?.toInt(),
      commentCount: (json['comment_count'] as num?)?.toInt() ?? 0,
      recentComments: ((json['recent_comments'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TaxonomyComment.fromJson)
          .toList(),
      review: json['review'] is Map<String, dynamic>
          ? TaxonomyReviewSummary.fromJson(
              json['review'] as Map<String, dynamic>,
            )
          : null,
      reviews: ((json['reviews'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TaxonomyReview.fromJson)
          .toList(),
      commentsClosed: json['comments_closed'] as bool? ?? false,
      exampleCount: (json['example_count'] as num?)?.toInt() ?? 0,
      examplesEnabled: json['examples_enabled'] as bool? ?? true,
      votesLocked: json['votes_locked'] as bool? ?? false,
      commentsLocked: json['comments_locked'] as bool? ?? false,
      examplesLocked: json['examples_locked'] as bool? ?? false,
    );
  }
}

class TaxonomySuggestionListResponse {
  final List<TaxonomySuggestion> result;
  final bool? hasMore;
  final int? numPages;
  final int? total;

  const TaxonomySuggestionListResponse({
    required this.result,
    this.hasMore,
    this.numPages,
    this.total,
  });

  factory TaxonomySuggestionListResponse.fromJson(Map<String, dynamic> json) {
    return TaxonomySuggestionListResponse(
      result: ((json['result'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TaxonomySuggestion.fromJson)
          .toList(),
      hasMore: json['has_more'] as bool?,
      numPages: (json['num_pages'] as num?)?.toInt(),
      total: (json['total'] as num?)?.toInt(),
    );
  }
}

class TaxonomySuggestionStats {
  final int pending;
  final int acceptedTotal;
  final int rejectedTotal;
  final int withdrawnTotal;
  final int accepted30d;
  final int accepted7d;
  final int created30d;
  final int renamed30d;
  final int merged30d;
  final int described30d;
  final int trendingCount;
  final int activeCount;
  final int declinedCount;
  final int heldCount;
  final List<TaxonomySuggestion> recentAccepted;

  const TaxonomySuggestionStats({
    required this.pending,
    required this.acceptedTotal,
    required this.rejectedTotal,
    this.withdrawnTotal = 0,
    required this.accepted30d,
    required this.accepted7d,
    required this.created30d,
    this.renamed30d = 0,
    this.merged30d = 0,
    this.described30d = 0,
    this.trendingCount = 0,
    this.activeCount = 0,
    this.declinedCount = 0,
    this.heldCount = 0,
    this.recentAccepted = const [],
  });

  factory TaxonomySuggestionStats.fromJson(Map<String, dynamic> json) {
    return TaxonomySuggestionStats(
      pending: (json['pending'] as num?)?.toInt() ?? 0,
      acceptedTotal: (json['accepted_total'] as num?)?.toInt() ?? 0,
      rejectedTotal: (json['rejected_total'] as num?)?.toInt() ?? 0,
      withdrawnTotal: (json['withdrawn_total'] as num?)?.toInt() ?? 0,
      accepted30d: (json['accepted_30d'] as num?)?.toInt() ?? 0,
      accepted7d: (json['accepted_7d'] as num?)?.toInt() ?? 0,
      created30d: (json['created_30d'] as num?)?.toInt() ?? 0,
      renamed30d: (json['renamed_30d'] as num?)?.toInt() ?? 0,
      merged30d: (json['merged_30d'] as num?)?.toInt() ?? 0,
      described30d: (json['described_30d'] as num?)?.toInt() ?? 0,
      trendingCount: (json['trending_count'] as num?)?.toInt() ?? 0,
      activeCount: (json['active_count'] as num?)?.toInt() ?? 0,
      declinedCount: (json['declined_count'] as num?)?.toInt() ?? 0,
      heldCount: (json['held_count'] as num?)?.toInt() ?? 0,
      recentAccepted: ((json['recent_accepted'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TaxonomySuggestion.fromJson)
          .toList(),
    );
  }
}

class TaxonomyCommentAuthor {
  final int id;
  final String username;
  final String slug;
  final String? avatarUrl;
  final bool isStaff;
  final bool isSuperuser;
  final List<String> roles;

  const TaxonomyCommentAuthor({
    required this.id,
    required this.username,
    required this.slug,
    this.avatarUrl,
    this.isStaff = false,
    this.isSuperuser = false,
    this.roles = const [],
  });

  factory TaxonomyCommentAuthor.fromJson(Map<String, dynamic> json) {
    return TaxonomyCommentAuthor(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String?,
      isStaff: json['is_staff'] as bool? ?? false,
      isSuperuser: json['is_superuser'] as bool? ?? false,
      roles: ((json['roles'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class TaxonomyComment {
  final String id;
  final String body;
  final TaxonomyCommentAuthor author;
  final String createdAt;
  final bool canDelete;
  final List<TaxonomyLinkPreview> linkPreviews;

  const TaxonomyComment({
    required this.id,
    required this.body,
    required this.author,
    required this.createdAt,
    this.canDelete = false,
    this.linkPreviews = const [],
  });

  factory TaxonomyComment.fromJson(Map<String, dynamic> json) {
    return TaxonomyComment(
      id: json['id']?.toString() ?? '',
      body: json['body'] as String? ?? '',
      author: TaxonomyCommentAuthor.fromJson(
        (json['author'] as Map<String, dynamic>?) ?? const {},
      ),
      createdAt: json['created_at'] as String? ?? '',
      canDelete: json['can_delete'] as bool? ?? false,
      linkPreviews: ((json['link_previews'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TaxonomyLinkPreview.fromJson)
          .toList(),
    );
  }
}

class TaxonomyCommentListResponse {
  final List<TaxonomyComment> result;
  final bool? hasMore;
  final int? numPages;
  final int? total;

  const TaxonomyCommentListResponse({
    required this.result,
    this.hasMore,
    this.numPages,
    this.total,
  });

  factory TaxonomyCommentListResponse.fromJson(Map<String, dynamic> json) {
    return TaxonomyCommentListResponse(
      result: ((json['result'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TaxonomyComment.fromJson)
          .toList(),
      hasMore: json['has_more'] as bool?,
      numPages: (json['num_pages'] as num?)?.toInt(),
      total: (json['total'] as num?)?.toInt(),
    );
  }
}

class TaxonomyExample {
  final GalleryListItem gallery;
  final List<PageInfo> pages;
  final String? note;
  final TaxonomySuggestionProposer addedBy;
  final String createdAt;

  const TaxonomyExample({
    required this.gallery,
    this.pages = const [],
    this.note,
    required this.addedBy,
    required this.createdAt,
  });

  factory TaxonomyExample.fromJson(Map<String, dynamic> json) {
    return TaxonomyExample(
      gallery: GalleryListItem.fromJson(
        (json['gallery'] as Map<String, dynamic>?) ?? const {},
      ),
      pages: ((json['pages'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PageInfo.fromJson)
          .toList(),
      note: json['note'] as String?,
      addedBy: TaxonomySuggestionProposer.fromJson(
        (json['added_by'] as Map<String, dynamic>?) ?? const {},
      ),
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}

class TaxonomyExampleListResponse {
  final List<TaxonomyExample> result;
  final int numPages;
  final int total;
  final bool hasMore;

  const TaxonomyExampleListResponse({
    required this.result,
    required this.numPages,
    required this.total,
    required this.hasMore,
  });

  factory TaxonomyExampleListResponse.fromJson(Map<String, dynamic> json) {
    return TaxonomyExampleListResponse(
      result: ((json['result'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TaxonomyExample.fromJson)
          .toList(),
      numPages: (json['num_pages'] as num?)?.toInt() ?? 1,
      total: (json['total'] as num?)?.toInt() ?? 0,
      hasMore: json['has_more'] as bool? ?? false,
    );
  }
}

class VoteResponse {
  final bool success;
  final int upvotes;
  final int downvotes;

  const VoteResponse({
    required this.success,
    required this.upvotes,
    required this.downvotes,
  });

  factory VoteResponse.fromJson(Map<String, dynamic> json) {
    return VoteResponse(
      success: json['success'] as bool? ?? false,
      upvotes: (json['upvotes'] as num?)?.toInt() ?? 0,
      downvotes: (json['downvotes'] as num?)?.toInt() ?? 0,
    );
  }
}
