import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../models/tag.dart';

class TagApi {
  final DioClient _client;

  TagApi(this._client);

  Future<TagPaginatedResponse> getTagsByType(
    String tagType, {
    String sort = 'popular',
    int page = 1,
    int perPage = 25,
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/tags/$tagType',
        queryParameters: {
          'sort': sort,
          'page': page,
          'per_page': perPage,
        },
      ),
      (data) => TagPaginatedResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<TagModel> getTagBySlug(String tagType, String slug) {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/tags/$tagType/$slug'),
      (data) => TagModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<TagModel>> getTagsByIds(List<int> ids) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/tags/ids',
        queryParameters: {'ids': ids.take(100).join(',')},
      ),
      (data) => (data as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(TagModel.fromJson)
          .toList(),
    );
  }

  Future<List<TagModel>> searchTags({
    String? type,
    String? query,
    int limit = 15,
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/tags/search',
        data: {
          if (type != null && type.isNotEmpty) 'type': type,
          'query': ?query,
          'limit': limit.clamp(1, 50),
        },
      ),
      (data) => (data as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(TagModel.fromJson)
          .toList(),
    );
  }
}
