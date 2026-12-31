import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/community.dart';
import 'core_providers.dart';

class BacklogQuery {
  final int page;
  final String? action;
  final int? tagId;
  final String sortBy;
  final String sort;

  const BacklogQuery({
    this.page = 1,
    this.action,
    this.tagId,
    this.sortBy = 'starvation',
    this.sort = 'asc',
  });

  BacklogQuery copyWith({
    int? page,
    String? action,
    bool clearAction = false,
    int? tagId,
    bool clearTagId = false,
    String? sortBy,
    String? sort,
  }) {
    return BacklogQuery(
      page: page ?? this.page,
      action: clearAction ? null : (action ?? this.action),
      tagId: clearTagId ? null : (tagId ?? this.tagId),
      sortBy: sortBy ?? this.sortBy,
      sort: sort ?? this.sort,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BacklogQuery &&
          other.page == page &&
          other.action == action &&
          other.tagId == tagId &&
          other.sortBy == sortBy &&
          other.sort == sort;

  @override
  int get hashCode => Object.hash(page, action, tagId, sortBy, sort);
}

final gtsBacklogProvider = FutureProvider.autoDispose
    .family<BacklogListResponse, BacklogQuery>((ref, query) {
  return ref.watch(communityApiProvider).getGtsBacklog(
        page: query.page,
        action: query.action,
        tagId: query.tagId,
        sortBy: query.sortBy,
        sort: query.sort,
      );
});

final gtsNewTagsProvider =
    FutureProvider.autoDispose<NewTagIndexResponse>((ref) {
  return ref.watch(communityApiProvider).getNewTags(limit: 30);
});

final taxonomyStatsProvider =
    FutureProvider.autoDispose<TaxonomySuggestionStats>((ref) {
  return ref.watch(communityApiProvider).getTaxonomyStats();
});

class TaxonomyQuery {
  final bool resolved;
  final String tier;
  final String status;
  final String? q;
  final String? action;
  final String? tagType;
  final String? discussion;
  final String? edited;
  final String? review;
  final String? held;
  final String? examples;
  final String sortBy;
  final String sort;
  final int page;

  const TaxonomyQuery({
    this.resolved = false,
    this.tier = 'all',
    this.status = 'all',
    this.q,
    this.action,
    this.tagType,
    this.discussion,
    this.edited,
    this.review,
    this.held,
    this.examples,
    this.sortBy = 'score',
    this.sort = 'desc',
    this.page = 1,
  });

  int get activeAdvancedFilterCount {
    var count = 0;
    if ((action ?? '').isNotEmpty) count++;
    if ((tagType ?? '').isNotEmpty) count++;
    if ((discussion ?? '').isNotEmpty) count++;
    if ((edited ?? '').isNotEmpty) count++;
    if ((review ?? '').isNotEmpty) count++;
    if (!resolved && (held ?? '').isNotEmpty) count++;
    if ((examples ?? '').isNotEmpty) count++;
    final defaultSortBy = resolved ? 'resolved_at' : 'score';
    if (sortBy != defaultSortBy || sort != 'desc') count++;
    return count;
  }

  TaxonomyQuery copyWith({
    bool? resolved,
    String? tier,
    String? status,
    String? q,
    bool clearQ = false,
    String? action,
    bool clearAction = false,
    String? tagType,
    bool clearTagType = false,
    String? discussion,
    bool clearDiscussion = false,
    String? edited,
    bool clearEdited = false,
    String? review,
    bool clearReview = false,
    String? held,
    bool clearHeld = false,
    String? examples,
    bool clearExamples = false,
    String? sortBy,
    String? sort,
    int? page,
  }) {
    return TaxonomyQuery(
      resolved: resolved ?? this.resolved,
      tier: tier ?? this.tier,
      status: status ?? this.status,
      q: clearQ ? null : (q ?? this.q),
      action: clearAction ? null : (action ?? this.action),
      tagType: clearTagType ? null : (tagType ?? this.tagType),
      discussion: clearDiscussion ? null : (discussion ?? this.discussion),
      edited: clearEdited ? null : (edited ?? this.edited),
      review: clearReview ? null : (review ?? this.review),
      held: clearHeld ? null : (held ?? this.held),
      examples: clearExamples ? null : (examples ?? this.examples),
      sortBy: sortBy ?? this.sortBy,
      sort: sort ?? this.sort,
      page: page ?? this.page,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaxonomyQuery &&
          other.resolved == resolved &&
          other.tier == tier &&
          other.status == status &&
          other.q == q &&
          other.action == action &&
          other.tagType == tagType &&
          other.discussion == discussion &&
          other.edited == edited &&
          other.review == review &&
          other.held == held &&
          other.examples == examples &&
          other.sortBy == sortBy &&
          other.sort == sort &&
          other.page == page;

  @override
  int get hashCode => Object.hash(
        resolved,
        tier,
        status,
        q,
        action,
        tagType,
        discussion,
        edited,
        review,
        held,
        examples,
        sortBy,
        sort,
        page,
      );
}

final taxonomyListProvider = FutureProvider.autoDispose
    .family<TaxonomySuggestionListResponse, TaxonomyQuery>((ref, q) {
  final api = ref.watch(communityApiProvider);
  if (q.resolved) {
    return api.getResolvedTaxonomy(
      status: q.status,
      page: q.page,
      q: q.q,
      action: q.action,
      tagType: q.tagType,
      discussion: q.discussion,
      edited: q.edited,
      review: q.review,
      examples: q.examples,
      sortBy: q.sortBy,
      sort: q.sort,
    );
  }
  return api.getTaxonomySuggestions(
    tier: q.tier,
    page: q.page,
    q: q.q,
    action: q.action,
    tagType: q.tagType,
    discussion: q.discussion,
    edited: q.edited,
    review: q.review,
    held: q.held,
    examples: q.examples,
    sortBy: q.sortBy,
    sort: q.sort,
  );
});

final taxonomyDetailProvider =
    FutureProvider.autoDispose.family<TaxonomySuggestion, String>((ref, id) {
  return ref.watch(communityApiProvider).getTaxonomyDetail(id);
});

class TaxonomyCommentsQuery {
  final String suggestionId;
  final int page;

  const TaxonomyCommentsQuery(this.suggestionId, {this.page = 1});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaxonomyCommentsQuery &&
          other.suggestionId == suggestionId &&
          other.page == page;

  @override
  int get hashCode => Object.hash(suggestionId, page);
}

final taxonomyCommentsPageProvider = FutureProvider.autoDispose
    .family<TaxonomyCommentListResponse, TaxonomyCommentsQuery>((ref, q) {
  return ref
      .watch(communityApiProvider)
      .getTaxonomyComments(q.suggestionId, page: q.page);
});

final taxonomyCommentsProvider = FutureProvider.autoDispose
    .family<TaxonomyCommentListResponse, String>((ref, id) {
  return ref.watch(taxonomyCommentsPageProvider(TaxonomyCommentsQuery(id)).future);
});

final taxonomyExamplesProvider = FutureProvider.autoDispose
    .family<TaxonomyExampleListResponse, String>((ref, id) {
  return ref.watch(communityApiProvider).getTaxonomyExamples(id);
});

final taxonomyEditsProvider = FutureProvider.autoDispose
    .family<List<TaxonomyEditEntry>, String>((ref, id) {
  return ref.watch(communityApiProvider).getTaxonomyEdits(id);
});

final taxonomyLinkServicesProvider =
    FutureProvider.autoDispose<TaxonomyLinkServices>((ref) {
  return ref.watch(communityApiProvider).getTaxonomyLinkServices();
});
