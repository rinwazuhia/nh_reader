import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../models/blacklist.dart';
import '../models/gallery.dart';
import '../models/pagination.dart';

class FavoritesBlacklistApi {
  final DioClient _client;

  FavoritesBlacklistApi(this._client);

  Future<PaginatedResponse<GalleryListItem>> getFavorites({
    String? query,
    int page = 1,
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/favorites',
        queryParameters: {
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          'page': page,
        },
      ),
      (data) => PaginatedResponse.fromJson(
        data as Map<String, dynamic>,
        GalleryListItem.fromJson,
      ),
    );
  }

  Future<int> getRandomFavoriteId() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/favorites/random'),
      (data) => ((data as Map<String, dynamic>)['id'] as num).toInt(),
    );
  }

  Future<BlacklistListResponse> getBlacklist() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/blacklist'),
      (data) => BlacklistListResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<BlacklistResponse> updateBlacklist({
    List<int> added = const [],
    List<int> removed = const [],
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/blacklist',
        data: {'added': added, 'removed': removed},
      ),
      (data) => BlacklistResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<int>> getBlacklistIds() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/blacklist/ids'),
      (data) => (data as List<dynamic>).map((e) => (e as num).toInt()).toList(),
    );
  }
}
