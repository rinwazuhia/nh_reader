import 'dart:async';
import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../storage/auth_storage.dart';
import 'api_exception.dart';

class DioClient {
  final AuthStorage authStorage;
  final VoidCallback? onTokensRefreshed;
  final VoidCallback? onAuthInvalidated;

  late final Dio dio;
  late final Dio _refreshDio;
  Completer<bool>? _refreshCompleter;

  DioClient({
    required this.authStorage,
    this.onTokensRefreshed,
    this.onAuthInvalidated,
  }) {
    final options = BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {
        'User-Agent': ApiConstants.userAgent,
        'Accept': 'application/json',
      },
    );

    dio = Dio(options);
    _refreshDio = Dio(options);

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final header = await authStorage.getAuthorizationHeader();
          if (header != null && header.isNotEmpty) {
            options.headers['Authorization'] = header;
          } else {
            options.headers.remove('Authorization');
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          final requestOptions = error.requestOptions;
          final alreadyRetried = requestOptions.extra['_retried'] == true;

          if (status == 401 &&
              !alreadyRetried &&
              !requestOptions.path.contains('/auth/refresh') &&
              !requestOptions.path.contains('/auth/login')) {
            final mode = await authStorage.getAuthMode();
            final refreshToken = await authStorage.getRefreshToken();
            if (mode == AuthMode.userToken &&
                refreshToken != null &&
                refreshToken.isNotEmpty) {
              final refreshed = await _attemptRefresh(refreshToken);
              if (refreshed) {
                requestOptions.extra['_retried'] = true;
                final newHeader = await authStorage.getAuthorizationHeader();
                if (newHeader != null) {
                  requestOptions.headers['Authorization'] = newHeader;
                }
                try {
                  final response = await dio.fetch(requestOptions);
                  return handler.resolve(response);
                } on DioException catch (retryErr) {
                  return handler.next(retryErr);
                }
              }
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  Future<bool> _attemptRefresh(String refreshToken) async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }
    _refreshCompleter = Completer<bool>();
    try {
      final resp = await _refreshDio.post<Map<String, dynamic>>(
        '${ApiConstants.apiPrefix}/auth/refresh',
        data: {'refresh_token': refreshToken},
      );
      final data = resp.data;
      if (data != null &&
          data['access_token'] is String &&
          data['refresh_token'] is String) {
        await authStorage.saveUserTokens(
          accessToken: data['access_token'] as String,
          refreshToken: data['refresh_token'] as String,
        );
        onTokensRefreshed?.call();
        _refreshCompleter!.complete(true);
        return true;
      }
      _refreshCompleter!.complete(false);
      return false;
    } catch (_) {
      await authStorage.clearAuth();
      onAuthInvalidated?.call();
      _refreshCompleter!.complete(false);
      return false;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<T> guard<T>(Future<Response<dynamic>> Function() call,
      T Function(dynamic data) parser) async {
    try {
      final response = await call();
      return parser(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

typedef VoidCallback = void Function();
