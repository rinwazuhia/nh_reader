import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../models/community.dart';

class CommunityApi {
  final DioClient _client;

  CommunityApi(this._client);

  // --- GTS (Gallery Tag Suggestions) ---
  Future<GallerySuggestionsBundle> getGallerySuggestions(int galleryId) {
    return _client.guard(
      () => _client.dio
          .get('${ApiConstants.apiPrefix}/galleries/$galleryId/suggestions'),
      (data) =>
          GallerySuggestionsBundle.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<SuggestionModel> createSuggestion({
    required int galleryId,
    required int tagId,
    String action = 'add',
    String powChallenge = '',
    String powNonce = '',
    String? captchaResponse,
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/galleries/$galleryId/suggestions',
        data: {
          'tag_id': tagId,
          'action': action,
          'pow_challenge': powChallenge,
          'pow_nonce': powNonce,
          if (captchaResponse != null && captchaResponse.isNotEmpty)
            'captcha_response': captchaResponse,
        },
      ),
      (data) => SuggestionModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<VoteResponse> voteOnSuggestion({
    required int galleryId,
    required String suggestionId,
    required int vote,
    String powChallenge = '',
    String powNonce = '',
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/galleries/$galleryId/suggestions/$suggestionId/vote',
        data: {
          'vote': vote,
          'pow_challenge': powChallenge,
          'pow_nonce': powNonce,
        },
      ),
      (data) => VoteResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<void> withdrawSuggestion({
    required int galleryId,
    required String suggestionId,
  }) {
    return _client.guard(
      () => _client.dio.delete(
        '${ApiConstants.apiPrefix}/galleries/$galleryId/suggestions/$suggestionId',
      ),
      (_) {},
    );
  }

  Future<BacklogListResponse> getGtsBacklog({
    int page = 1,
    int perPage = 20,
    int? tagId,
    String? action,
    String sortBy = 'starvation',
    String sort = 'asc',
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/gts/backlog',
        queryParameters: {
          'page': page,
          'per_page': perPage,
          'tag_id': ?tagId,
          if (action != null && action.isNotEmpty) 'action': action,
          'sort_by': sortBy,
          'sort': sort,
        },
      ),
      (data) => BacklogListResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<NewTagIndexResponse> getNewTags({int limit = 25}) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/gts/new-tags',
        queryParameters: {'limit': limit},
      ),
      (data) => NewTagIndexResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  // --- Taxonomy ---
  Future<TaxonomySuggestionListResponse> getTaxonomySuggestions({
    String tier = 'all',
    int page = 1,
    int perPage = 30,
    String? q,
    int? targetTagId,
    String? action,
    String? tagType,
    String? discussion,
    String? edited,
    String? review,
    String? held,
    String? examples,
    String sortBy = 'score',
    String sort = 'desc',
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/taxonomy',
        queryParameters: {
          'tier': tier,
          'page': page,
          'per_page': perPage,
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          'target_tag_id': ?targetTagId,
          if (action != null && action.isNotEmpty) 'action': action,
          if (tagType != null && tagType.isNotEmpty) 'tag_type': tagType,
          if (discussion != null && discussion.isNotEmpty)
            'discussion': discussion,
          if (edited != null && edited.isNotEmpty) 'edited': edited,
          if (review != null && review.isNotEmpty) 'review': review,
          if (held != null && held.isNotEmpty) 'held': held,
          if (examples != null && examples.isNotEmpty) 'examples': examples,
          'sort_by': sortBy,
          'sort': sort,
        },
      ),
      (data) =>
          TaxonomySuggestionListResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<TaxonomySuggestionListResponse> getResolvedTaxonomy({
    String status = 'all',
    int page = 1,
    int perPage = 25,
    String? q,
    String? action,
    String? tagType,
    String? discussion,
    String? edited,
    String? review,
    String? examples,
    String sortBy = 'resolved_at',
    String sort = 'desc',
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/taxonomy/resolved',
        queryParameters: {
          'status': status,
          'page': page,
          'per_page': perPage,
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          if (action != null && action.isNotEmpty) 'action': action,
          if (tagType != null && tagType.isNotEmpty) 'tag_type': tagType,
          if (discussion != null && discussion.isNotEmpty)
            'discussion': discussion,
          if (edited != null && edited.isNotEmpty) 'edited': edited,
          if (review != null && review.isNotEmpty) 'review': review,
          if (examples != null && examples.isNotEmpty) 'examples': examples,
          'sort_by': sortBy,
          'sort': sort,
        },
      ),
      (data) =>
          TaxonomySuggestionListResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<TaxonomySuggestionStats> getTaxonomyStats() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/taxonomy/stats'),
      (data) =>
          TaxonomySuggestionStats.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<TaxonomySuggestion> getTaxonomyDetail(String suggestionId) {
    return _client.guard(
      () => _client.dio
          .get('${ApiConstants.apiPrefix}/taxonomy/$suggestionId'),
      (data) => TaxonomySuggestion.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<TaxonomyEditEntry>> getTaxonomyEdits(String suggestionId) {
    return _client.guard(
      () => _client.dio
          .get('${ApiConstants.apiPrefix}/taxonomy/$suggestionId/edits'),
      (data) {
        final map = data as Map<String, dynamic>;
        return ((map['result'] as List<dynamic>?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(TaxonomyEditEntry.fromJson)
            .toList();
      },
    );
  }

  Future<TaxonomyLinkServices> getTaxonomyLinkServices() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/taxonomy/link-services'),
      (data) => TaxonomyLinkServices.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<TaxonomySuggestion> createTaxonomySuggestion({
    required String action,
    int? targetTagId,
    int? mergeIntoTagId,
    String? newName,
    String? newType,
    String? newDescription,
    String? proposerNote,
    String? linkUrl,
    String? linkOp,
    String powChallenge = '',
    String powNonce = '',
    String? captchaResponse,
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/taxonomy',
        data: {
          'action': action,
          'target_tag_id': ?targetTagId,
          'merge_into_tag_id': ?mergeIntoTagId,
          if (newName != null && newName.trim().isNotEmpty)
            'new_name': newName.trim(),
          if (newType != null && newType.trim().isNotEmpty)
            'new_type': newType.trim(),
          if (newDescription != null && newDescription.trim().isNotEmpty)
            'new_description': newDescription.trim(),
          if (proposerNote != null && proposerNote.trim().isNotEmpty)
            'proposer_note': proposerNote.trim(),
          if (linkUrl != null && linkUrl.trim().isNotEmpty)
            'link_url': linkUrl.trim(),
          if (linkOp != null && linkOp.trim().isNotEmpty)
            'link_op': linkOp.trim(),
          'pow_challenge': powChallenge,
          'pow_nonce': powNonce,
          if (captchaResponse != null && captchaResponse.isNotEmpty)
            'captcha_response': captchaResponse,
        },
      ),
      (data) => TaxonomySuggestion.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<VoteResponse> voteTaxonomy({
    required String suggestionId,
    required int vote,
    String powChallenge = '',
    String powNonce = '',
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/taxonomy/$suggestionId/vote',
        data: {
          'vote': vote,
          'pow_challenge': powChallenge,
          'pow_nonce': powNonce,
        },
      ),
      (data) => VoteResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<TaxonomyCommentListResponse> getTaxonomyComments(
    String suggestionId, {
    int page = 1,
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/taxonomy/$suggestionId/comments',
        queryParameters: {'page': page},
      ),
      (data) =>
          TaxonomyCommentListResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<TaxonomyComment> createTaxonomyComment({
    required String suggestionId,
    required String body,
    String powChallenge = '',
    String powNonce = '',
    String? captchaResponse,
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/taxonomy/$suggestionId/comments',
        data: {
          'body': body,
          'pow_challenge': powChallenge,
          'pow_nonce': powNonce,
          if (captchaResponse != null && captchaResponse.isNotEmpty)
            'captcha_response': captchaResponse,
        },
      ),
      (data) => TaxonomyComment.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<void> deleteTaxonomyComment(String suggestionId, String commentId) {
    return _client.guard(
      () => _client.dio.delete(
        '${ApiConstants.apiPrefix}/taxonomy/$suggestionId/comments/$commentId',
      ),
      (_) {},
    );
  }

  Future<void> flagTaxonomyComment({
    required String suggestionId,
    required String commentId,
    required String category,
    String reason = '',
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/taxonomy/$suggestionId/comments/$commentId/flag',
        data: {'category': category, 'reason': reason},
      ),
      (_) {},
    );
  }

  Future<TaxonomyExampleListResponse> getTaxonomyExamples(
    String suggestionId, {
    int page = 1,
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/taxonomy/$suggestionId/examples',
        queryParameters: {'page': page},
      ),
      (data) =>
          TaxonomyExampleListResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<void> addTaxonomyExample({
    required String suggestionId,
    required int galleryId,
    List<int> pages = const [],
    String? note,
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/taxonomy/$suggestionId/examples',
        data: {
          'gallery_id': galleryId,
          'pages': pages,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      ),
      (_) {},
    );
  }

  Future<void> removeTaxonomyExample(String suggestionId, int galleryId) {
    return _client.guard(
      () => _client.dio.delete(
        '${ApiConstants.apiPrefix}/taxonomy/$suggestionId/examples/$galleryId',
      ),
      (_) {},
    );
  }
}
