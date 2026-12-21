import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../models/auth.dart';

class AuthApi {
  final DioClient _client;

  AuthApi(this._client);

  Future<TokenResponse> login({
    required String username,
    required String password,
    String powChallenge = '',
    String powNonce = '',
    String captchaResponse = '',
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/auth/login',
        data: {
          'username': username,
          'password': password,
          'pow_challenge': powChallenge,
          'pow_nonce': powNonce,
          'captcha_response': captchaResponse,
        },
      ),
      (data) => TokenResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<TokenResponse> register({
    required String username,
    required String email,
    required String password,
    String powChallenge = '',
    String powNonce = '',
    String captchaResponse = '',
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/auth/register',
        data: {
          'username': username,
          'email': email,
          'password': password,
          'pow_challenge': powChallenge,
          'pow_nonce': powNonce,
          'captcha_response': captchaResponse,
        },
      ),
      (data) => TokenResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<TokenResponse> refresh(String refreshToken) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/auth/refresh',
        data: {'refresh_token': refreshToken},
      ),
      (data) => TokenResponse.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<void> logout(String refreshToken) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/auth/logout',
        data: {'refresh_token': refreshToken},
      ),
      (_) {},
    );
  }

  Future<void> logoutAll() {
    return _client.guard(
      () => _client.dio.post('${ApiConstants.apiPrefix}/auth/logout/all'),
      (_) {},
    );
  }

  Future<List<SessionListItem>> getSessions({String? refreshToken}) {
    return _client.guard(
      () => _client.dio.get(
        '${ApiConstants.apiPrefix}/auth/sessions',
        options: refreshToken != null
            ? Options(headers: {'x-refresh-token': refreshToken})
            : null,
      ),
      (data) => (data as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(SessionListItem.fromJson)
          .toList(),
    );
  }

  Future<void> revokeSession(String sessionId) {
    return _client.guard(
      () => _client.dio
          .delete('${ApiConstants.apiPrefix}/auth/sessions/$sessionId'),
      (_) {},
    );
  }

  Future<void> requestPasswordReset({
    required String usernameOrEmail,
    String powChallenge = '',
    String powNonce = '',
    String captchaResponse = '',
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/auth/reset',
        data: {
          'username_or_email': usernameOrEmail,
          'pow_challenge': powChallenge,
          'pow_nonce': powNonce,
          'captcha_response': captchaResponse,
        },
      ),
      (_) {},
    );
  }

  Future<void> confirmPasswordReset({
    required String token,
    required String password,
    String powChallenge = '',
    String powNonce = '',
    String captchaResponse = '',
  }) {
    return _client.guard(
      () => _client.dio.post(
        '${ApiConstants.apiPrefix}/auth/reset/confirm',
        data: {
          'token': token,
          'password': password,
          'pow_challenge': powChallenge,
          'pow_nonce': powNonce,
          'captcha_response': captchaResponse,
        },
      ),
      (_) {},
    );
  }
}
