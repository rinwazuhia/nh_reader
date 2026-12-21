import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../models/gallery.dart';
import '../models/pagination.dart';

class GalleryApi {
  final DioClient _client;

  GalleryApi(this._client);

  Future<PaginatedResponse<GalleryListItem>> getGalleries({
    int page = 1,
    int perPage = 25,
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/galleries',
        queryParameters: {'page': page, 'per_page': perPage},
      ),
      (data) => PaginatedResponse.fromJson(
        data as Map<String, dynamic>,
        GalleryListItem.fromJson,
      ),
    );
  }

  Future<List<GalleryListItem>> getPopularGalleries() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/galleries/popular'),
      (data) => (data as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(GalleryListItem.fromJson)
          .toList(),
    );
  }

  Future<int> getRandomGalleryId() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/galleries/random'),
      (data) => ((data as Map<String, dynamic>)['id'] as num).toInt(),
    );
  }

  Future<PaginatedResponse<GalleryListItem>> getGalleriesByTag({
    required int tagId,
    String sort = 'date',
    int page = 1,
    int perPage = 25,
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/galleries/tagged',
        queryParameters: {
          'tag_id': tagId,
          'sort': sort,
          'page': page,
          'per_page': perPage,
        },
      ),
      (data) => PaginatedResponse.fromJson(
        data as Map<String, dynamic>,
        GalleryListItem.fromJson,
      ),
    );
  }

  Future<GalleryDetail> getGallery(
    int galleryId, {
    String include = 'comments,related,favorite,suggestions',
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/galleries/$galleryId',
        queryParameters: include.isNotEmpty ? {'include': include} : null,
      ),
      (data) => GalleryDetail.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<GalleryListItem>> getRelatedGalleries(int galleryId) {
    return _client.guard(
      () => _client.dio
          .get('${ApiConstants.apiPrefix}/galleries/$galleryId/related'),
      (data) {
        final map = data as Map<String, dynamic>;
        return ((map['result'] as List<dynamic>?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(GalleryListItem.fromJson)
            .toList();
      },
    );
  }

  Future<FavoriteResponse> checkFavorite(int galleryId) {
    return _client.guard(
      () => _client.dio
          .get('${ApiConstants.apiPrefix}/galleries/$galleryId/favorite'),
      (data) => FavoriteResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<FavoriteResponse> addFavorite(int galleryId) {
    return _client.guard(
      () => _client.dio
          .post('${ApiConstants.apiPrefix}/galleries/$galleryId/favorite'),
      (data) => FavoriteResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<FavoriteResponse> removeFavorite(int galleryId) {
    return _client.guard(
      () => _client.dio
          .delete('${ApiConstants.apiPrefix}/galleries/$galleryId/favorite'),
      (data) => FavoriteResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<DownloadResponse> getDownloadUrl(
    int galleryId, {
    String format = 'zip',
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/galleries/$galleryId/download',
        queryParameters: {'format': format},
      ),
      (data) => DownloadResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<SubmitEditResponse> submitEdit(
    int galleryId,
    SubmitEditRequest request,
  ) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/galleries/$galleryId/edit',
        data: request.toJson(),
      ),
      (data) => SubmitEditResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<PaginatedResponse<GalleryListItem>> search({
    required String query,
    String sort = 'date',
    int page = 1,
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/search',
        queryParameters: {
          'query': query,
          'sort': sort,
          'page': page,
        },
      ),
      (data) => PaginatedResponse.fromJson(
        data as Map<String, dynamic>,
        GalleryListItem.fromJson,
      ),
    );
  }
}
