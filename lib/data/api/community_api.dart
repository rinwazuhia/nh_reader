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
    String? action,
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
          if (q != null && q.isNotEmpty) 'q': q,
          if (action != null && action.isNotEmpty) 'action': action,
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
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/taxonomy/resolved',
        queryParameters: {
          'status': status,
          'page': page,
          'per_page': perPage,
          if (q != null && q.isNotEmpty) 'q': q,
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
}
