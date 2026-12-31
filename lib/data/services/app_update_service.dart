import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/constants/update_constants.dart';
import '../models/app_update.dart';

class AppUpdateService {
  static const MethodChannel _channel =
      MethodChannel(UpdateConstants.updaterChannel);

  final Dio _dio;
  final bool hasCustomHttpClient;
  final Future<AppPlatformInfo> Function()? _versionInfoProvider;
  final Future<Directory> Function()? _cacheDirProvider;
  final Future<bool> Function()? _canInstallProvider;
  final Future<bool> Function()? _openSettingsProvider;
  final Future<bool> Function(String path)? _installApkProvider;
  final bool? _isAndroidOverride;

  AppUpdateService({
    Dio? httpClient,
    Future<AppPlatformInfo> Function()? versionInfoProvider,
    Future<Directory> Function()? cacheDirProvider,
    Future<bool> Function()? canInstallProvider,
    Future<bool> Function()? openSettingsProvider,
    Future<bool> Function(String path)? installApkProvider,
    bool? isAndroidOverride,
  })  : _dio = httpClient ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(minutes: 5),
                headers: const {
                  'Accept': 'application/vnd.github+json',
                  'User-Agent': 'NhReader/1.0.0 (Flutter Mobile Client)',
                },
              ),
            ),
        hasCustomHttpClient = httpClient != null,
        _versionInfoProvider = versionInfoProvider,
        _cacheDirProvider = cacheDirProvider,
        _canInstallProvider = canInstallProvider,
        _openSettingsProvider = openSettingsProvider,
        _installApkProvider = installApkProvider,
        _isAndroidOverride = isAndroidOverride;

  bool get isAndroid => _isAndroidOverride ?? Platform.isAndroid;

  Future<AppPlatformInfo> getAppVersionInfo() async {
    if (_versionInfoProvider != null) {
      return _versionInfoProvider();
    }
    if (!isAndroid) {
      return const AppPlatformInfo(
        versionName: UpdateConstants.fallbackVersionName,
        versionCode: UpdateConstants.fallbackVersionCode,
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getAppVersionInfo',
      );
      if (raw == null) {
        return const AppPlatformInfo(
          versionName: UpdateConstants.fallbackVersionName,
          versionCode: UpdateConstants.fallbackVersionCode,
        );
      }
      final abis = ((raw['supportedAbis'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList();
      return AppPlatformInfo(
        versionName:
            raw['versionName'] as String? ?? UpdateConstants.fallbackVersionName,
        versionCode: (raw['versionCode'] as num?)?.toInt() ??
            UpdateConstants.fallbackVersionCode,
        supportedAbis: abis,
      );
    } on MissingPluginException {
      return const AppPlatformInfo(
        versionName: UpdateConstants.fallbackVersionName,
        versionCode: UpdateConstants.fallbackVersionCode,
      );
    } on PlatformException {
      return const AppPlatformInfo(
        versionName: UpdateConstants.fallbackVersionName,
        versionCode: UpdateConstants.fallbackVersionCode,
      );
    }
  }

  static List<String> _abiTokensFor(String abi) {
    switch (abi.toLowerCase()) {
      case 'arm64-v8a':
        return const ['arm64-v8a', 'arm64', 'aarch64'];
      case 'armeabi-v7a':
        return const ['armeabi-v7a', 'armeabi', 'armv7', 'arm32'];
      case 'x86_64':
        return const ['x86_64', 'x64', 'amd64'];
      case 'x86':
        return const ['x86', 'i686'];
      default:
        return [abi.toLowerCase()];
    }
  }

  static bool _matchesAbiToken(String lowerName, String token, String abi) {
    if (abi.toLowerCase() == 'x86' && lowerName.contains('x86_64')) {
      return false;
    }
    return lowerName.contains(token);
  }

  static bool _containsAnyKnownAbi(String lowerName) {
    const allTokens = [
      'arm64-v8a',
      'arm64',
      'aarch64',
      'armeabi-v7a',
      'armeabi',
      'armv7',
      'arm32',
      'x86_64',
      'x64',
      'amd64',
      'x86',
      'i686',
    ];
    return allTokens.any(lowerName.contains);
  }

  static ReleaseAsset? selectBestApkAsset(
    List<ReleaseAsset> assets,
    List<String> supportedAbis,
  ) {
    final apks = assets
        .where((a) =>
            a.name.toLowerCase().endsWith('.apk') && a.downloadUrl.isNotEmpty)
        .toList();
    if (apks.isEmpty) return null;

    for (final abi in supportedAbis) {
      final tokens = _abiTokensFor(abi);
      for (final token in tokens) {
        for (final asset in apks) {
          if (_matchesAbiToken(asset.name.toLowerCase(), token, abi)) {
            return asset;
          }
        }
      }
    }

    for (final asset in apks) {
      if (asset.name.toLowerCase().contains('universal')) {
        return asset;
      }
    }

    for (final asset in apks) {
      if (!_containsAnyKnownAbi(asset.name.toLowerCase())) {
        return asset;
      }
    }

    if (apks.length == 1) {
      return apks.first;
    }
    return null;
  }

  Future<AppUpdateInfo?> checkForUpdate({AppPlatformInfo? platformInfo}) async {
    final info = platformInfo ?? await getAppVersionInfo();
    final currentVersion = AppVersion.tryParse(info.versionName) ??
        const AppVersion(major: 1, minor: 0, patch: 0, raw: '1.0.0');

    final response = await _dio.get<Map<String, dynamic>>(
      UpdateConstants.latestReleaseApiUrl,
      options: Options(
        headers: {
          'Accept': 'application/vnd.github+json',
          'User-Agent':
              'NhReader/${info.versionName} (Flutter Mobile Client)',
        },
      ),
    );
    final data = response.data;
    if (data == null) return null;
    if (data['draft'] == true || data['prerelease'] == true) {
      return null;
    }

    final tagName = data['tag_name'] as String? ?? '';
    final latestVersion = AppVersion.tryParse(tagName);
    if (latestVersion == null || !latestVersion.isNewerThan(currentVersion)) {
      return null;
    }

    final assets = ((data['assets'] as List<dynamic>?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ReleaseAsset.fromJson)
        .toList();
    final selectedAsset = selectBestApkAsset(assets, info.supportedAbis);

    return AppUpdateInfo(
      currentVersion: currentVersion,
      latestVersion: latestVersion,
      tagName: tagName,
      releaseName: (data['name'] as String?)?.trim().isNotEmpty == true
          ? (data['name'] as String).trim()
          : tagName,
      changelog: (data['body'] as String? ?? '').trim(),
      htmlUrl: (data['html_url'] as String?)?.trim().isNotEmpty == true
          ? (data['html_url'] as String).trim()
          : UpdateConstants.releasesPageUrl,
      publishedAt: data['published_at'] as String?,
      asset: selectedAsset,
    );
  }

  Future<Directory> _getUpdatesDir() async {
    final base = _cacheDirProvider != null
        ? await _cacheDirProvider()
        : await getTemporaryDirectory();
    final updatesDir = Directory('${base.path}${Platform.pathSeparator}updates');
    if (!updatesDir.existsSync()) {
      await updatesDir.create(recursive: true);
    }
    return updatesDir;
  }

  Future<void> cleanupOldUpdates() async {
    try {
      final dir = await _getUpdatesDir();
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File) {
          final lower = entity.path.toLowerCase();
          if (lower.endsWith('.apk') || lower.endsWith('.part')) {
            await entity.delete();
          }
        }
      }
    } catch (_) {}
  }

  Future<String> downloadUpdate(
    ReleaseAsset asset, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    await cleanupOldUpdates();
    final dir = await _getUpdatesDir();
    final safeName = asset.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final finalPath = '${dir.path}${Platform.pathSeparator}$safeName';
    final partPath = '$finalPath.part';
    final partFile = File(partPath);
    final finalFile = File(finalPath);

    try {
      await _dio.download(
        asset.downloadUrl,
        partPath,
        cancelToken: cancelToken,
        options: Options(
          headers: const {
            'Accept': 'application/octet-stream',
            'User-Agent': 'NhReader/1.0.0 (Flutter Mobile Client)',
          },
        ),
        onReceiveProgress: (received, total) {
          final effectiveTotal = total > 0 ? total : asset.sizeBytes;
          onProgress?.call(received, effectiveTotal);
        },
      );

      if (!partFile.existsSync()) {
        throw Exception('Downloaded file is missing');
      }

      if (asset.sizeBytes > 0) {
        final actualSize = await partFile.length();
        if (actualSize != asset.sizeBytes) {
          throw Exception(
            'Downloaded file size mismatch (expected ${asset.sizeBytes}, got $actualSize)',
          );
        }
      }

      if (finalFile.existsSync()) {
        await finalFile.delete();
      }
      await partFile.rename(finalPath);
      return finalPath;
    } catch (_) {
      if (partFile.existsSync()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  Future<bool> canRequestPackageInstalls() async {
    if (_canInstallProvider != null) {
      return _canInstallProvider();
    }
    if (!isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('canRequestPackageInstalls') ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> openUnknownSourcesSettings() async {
    if (_openSettingsProvider != null) {
      return _openSettingsProvider();
    }
    if (!isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('openUnknownSourcesSettings') ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> installDownloadedApk(String path) async {
    if (!File(path).existsSync()) {
      return false;
    }
    if (_installApkProvider != null) {
      return _installApkProvider(path);
    }
    if (!isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('installApk', {'path': path}) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
