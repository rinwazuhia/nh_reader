import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/community.dart';
import 'core_providers.dart';

final gtsBacklogProvider =
    FutureProvider.autoDispose.family<BacklogListResponse, int>((ref, page) {
  return ref.watch(communityApiProvider).getGtsBacklog(page: page);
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
  final int page;

  const TaxonomyQuery({
    this.resolved = false,
    this.tier = 'all',
    this.page = 1,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaxonomyQuery &&
          other.resolved == resolved &&
          other.tier == tier &&
          other.page == page;

  @override
  int get hashCode => Object.hash(resolved, tier, page);
}

final taxonomyListProvider = FutureProvider.autoDispose
    .family<TaxonomySuggestionListResponse, TaxonomyQuery>((ref, q) {
  final api = ref.watch(communityApiProvider);
  if (q.resolved) {
    return api.getResolvedTaxonomy(page: q.page);
  }
  return api.getTaxonomySuggestions(tier: q.tier, page: q.page);
});

final taxonomyDetailProvider =
    FutureProvider.autoDispose.family<TaxonomySuggestion, String>((ref, id) {
  return ref.watch(communityApiProvider).getTaxonomyDetail(id);
});

final taxonomyCommentsProvider = FutureProvider.autoDispose
    .family<TaxonomyCommentListResponse, String>((ref, id) {
  return ref.watch(communityApiProvider).getTaxonomyComments(id);
});

final taxonomyExamplesProvider = FutureProvider.autoDispose
    .family<TaxonomyExampleListResponse, String>((ref, id) {
  return ref.watch(communityApiProvider).getTaxonomyExamples(id);
});
