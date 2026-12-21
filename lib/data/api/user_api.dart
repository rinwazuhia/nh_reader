import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../models/user.dart';

class UserApi {
  final DioClient _client;

  UserApi(this._client);

  Future<UserMe> getMe() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/user'),
      (data) => UserMe.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<UpdateProfileResponse> updateProfile(UpdateProfileRequest request) {
    return _client.guard(
      () => _client.dio.put(
        '${ApiConstants.apiPrefix}/user',
        data: request.toJson(),
      ),
      (data) => UpdateProfileResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<void> deleteAccount({
    required String password,
    required String confirmation,
  }) {
    return _client.guard(
      () => _client.dio.delete(
        '${ApiConstants.apiPrefix}/user',
        data: {'password': password, 'confirmation': confirmation},
      ),
      (_) {},
    );
  }

  Future<String?> uploadAvatar(String filePath) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath),
    });
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/user/avatar',
        data: formData,
      ),
      (data) => (data as Map<String, dynamic>)['avatar_url'] as String?,
    );
  }

  Future<List<ApiKeyListItem>> listApiKeys() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/user/keys'),
      (data) => (data as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(ApiKeyListItem.fromJson)
          .toList(),
    );
  }

  Future<ApiKeyCreateResponse> createApiKey({
    required String name,
    String purpose = '',
    String powChallenge = '',
    String powNonce = '',
    String captchaResponse = '',
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/user/keys',
        data: {
          'name': name,
          'purpose': purpose,
          'pow_challenge': powChallenge,
          'pow_nonce': powNonce,
          'captcha_response': captchaResponse,
        },
      ),
      (data) => ApiKeyCreateResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<void> revokeApiKey(String keyId) {
    return _client.guard(
      () => _client.dio.delete('${ApiConstants.apiPrefix}/user/keys/$keyId'),
      (_) {},
    );
  }

  Future<UserProfile> getUserProfile(int userId, String slug) {
    final safeSlug = slug.isEmpty ? 'user' : slug;
    return _client.guard(
      () => _client.dio
          .get('${ApiConstants.apiPrefix}/users/$userId/$safeSlug'),
      (data) => UserProfile.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<void> flagUser({
    required int userId,
    required String category,
    String reason = '',
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/users/$userId/flag',
        data: {'category': category, 'reason': reason},
      ),
      (_) {},
    );
  }
}
