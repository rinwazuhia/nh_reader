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

class TaxonomySuggestion {
  final String id;
  final String action;
  final String status;
  final int score;
  final int voterCount;
  final TaxonomySuggestionProposer proposer;
  final String? proposerNote;
  final String createdAt;
  final String? resolvedAt;
  final String? resolutionNote;
  final TaxonomySuggestionTag? targetTag;
  final TaxonomySuggestionTag? mergeIntoTag;
  final String? newName;
  final String? newType;
  final String? newDescription;
  final int? myVote;
  final String? tier;
  final int commentCount;
  final int exampleCount;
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
    this.resolvedAt,
    this.resolutionNote,
    this.targetTag,
    this.mergeIntoTag,
    this.newName,
    this.newType,
    this.newDescription,
    this.myVote,
    this.tier,
    this.commentCount = 0,
    this.exampleCount = 0,
    this.votesLocked = false,
    this.commentsLocked = false,
    this.examplesLocked = false,
  });

  String get displayTitle {
    switch (action) {
      case 'create':
        return 'Create ${newType ?? 'tag'}: ${newName ?? ''}';
      case 'rename':
        return 'Rename "${targetTag?.name ?? ''}" -> "${newName ?? ''}"';
      case 'merge':
        return 'Merge "${targetTag?.name ?? ''}" -> "${mergeIntoTag?.name ?? ''}"';
      case 'describe':
        return 'Describe ${targetTag?.name ?? ''}';
      case 'link':
        return 'Link ${targetTag?.name ?? ''}';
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
      resolvedAt: json['resolved_at'] as String?,
      resolutionNote: json['resolution_note'] as String?,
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
      myVote: (json['my_vote'] as num?)?.toInt(),
      tier: json['tier'] as String?,
      commentCount: (json['comment_count'] as num?)?.toInt() ?? 0,
      exampleCount: (json['example_count'] as num?)?.toInt() ?? 0,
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
  final int accepted30d;
  final int accepted7d;
  final int created30d;

  const TaxonomySuggestionStats({
    required this.pending,
    required this.acceptedTotal,
    required this.rejectedTotal,
    required this.accepted30d,
    required this.accepted7d,
    required this.created30d,
  });

  factory TaxonomySuggestionStats.fromJson(Map<String, dynamic> json) {
    return TaxonomySuggestionStats(
      pending: (json['pending'] as num?)?.toInt() ?? 0,
      acceptedTotal: (json['accepted_total'] as num?)?.toInt() ?? 0,
      rejectedTotal: (json['rejected_total'] as num?)?.toInt() ?? 0,
      accepted30d: (json['accepted_30d'] as num?)?.toInt() ?? 0,
      accepted7d: (json['accepted_7d'] as num?)?.toInt() ?? 0,
      created30d: (json['created_30d'] as num?)?.toInt() ?? 0,
    );
  }
}

class TaxonomyCommentAuthor {
  final int id;
  final String username;
  final String slug;
  final String? avatarUrl;
  final bool isStaff;

  const TaxonomyCommentAuthor({
    required this.id,
    required this.username,
    required this.slug,
    this.avatarUrl,
    this.isStaff = false,
  });

  factory TaxonomyCommentAuthor.fromJson(Map<String, dynamic> json) {
    return TaxonomyCommentAuthor(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String?,
      isStaff: json['is_staff'] as bool? ?? false,
    );
  }
}

class TaxonomyComment {
  final String id;
  final String body;
  final TaxonomyCommentAuthor author;
  final String createdAt;
  final bool canDelete;

  const TaxonomyComment({
    required this.id,
    required this.body,
    required this.author,
    required this.createdAt,
    this.canDelete = false,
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
  final String? note;
  final TaxonomySuggestionProposer addedBy;
  final String createdAt;

  const TaxonomyExample({
    required this.gallery,
    this.note,
    required this.addedBy,
    required this.createdAt,
  });

  factory TaxonomyExample.fromJson(Map<String, dynamic> json) {
    return TaxonomyExample(
      gallery: GalleryListItem.fromJson(
        (json['gallery'] as Map<String, dynamic>?) ?? const {},
      ),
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
