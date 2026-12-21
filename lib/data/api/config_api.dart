import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../models/cdn_config.dart';

class ConfigApi {
  final DioClient _client;

  ConfigApi(this._client);

  Future<ApiRootInfo> getRoot() {
    return _client.guard(
      () => _client.dio.get(ApiConstants.apiPrefix),
      (data) => ApiRootInfo.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<CdnConfig> getCdn() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/cdn'),
      (data) => CdnConfig.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<AppConfig> getConfig() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/config'),
      (data) => AppConfig.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<PoWChallenge> getPow() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/pow'),
      (data) => PoWChallenge.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<CaptchaInfo> getCaptcha() {
    return _client.guard(
      () => _client.dio.get('${ApiConstants.apiPrefix}/captcha'),
      (data) => CaptchaInfo.fromJson(data as Map<String, dynamic>),
    );
  }
}
