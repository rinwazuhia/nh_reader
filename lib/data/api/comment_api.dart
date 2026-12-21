import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../models/comment.dart';
import '../models/pagination.dart';

class CommentApi {
  final DioClient _client;

  CommentApi(this._client);

  Future<PaginatedResponse<CommentModel>> getComments(
    int galleryId, {
    int page = 1,
    int perPage = 50,
  }) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/galleries/$galleryId/comments',
        queryParameters: {'page': page, 'per_page': perPage},
      ),
      (data) => PaginatedResponse.fromJson(
        data as Map<String, dynamic>,
        CommentModel.fromJson,
      ),
    );
  }

  Future<int> getCommentCount(int galleryId) {
    return _client.guard(
      () => _client.dio
          .get('${ApiConstants.apiPrefix}/galleries/$galleryId/comments/count'),
      (data) => (data as num).toInt(),
    );
  }

  Future<CommentModel> createComment({
    required int galleryId,
    required String body,
    String powChallenge = '',
    String powNonce = '',
    String? captchaResponse,
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/galleries/$galleryId/comments',
        data: {
          'body': body,
          'pow_challenge': powChallenge,
          'pow_nonce': powNonce,
          if (captchaResponse != null && captchaResponse.isNotEmpty)
            'captcha_response': captchaResponse,
        },
      ),
      (data) => CommentModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<void> deleteComment(int commentId) {
    return _client.guard(
      () => _client.dio.delete('${ApiConstants.apiPrefix}/comments/$commentId'),
      (_) {},
    );
  }

  Future<void> flagComment({
    required int commentId,
    required String category,
    String reason = '',
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/comments/$commentId/flag',
        data: {'category': category, 'reason': reason},
      ),
      (_) {},
    );
  }
}
