import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/update_constants.dart';
import '../core/storage/local_storage.dart';
import '../data/models/app_update.dart';
import '../data/services/app_update_service.dart';
import 'core_providers.dart';

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  return AppUpdateService();
});

class AppUpdateNotifier extends StateNotifier<AppUpdateState> {
  final AppUpdateService _service;
  final LocalStorage _storage;
  final bool Function() _autoCheckEnabled;
  final DateTime Function() _clock;
  CancelToken? _cancelToken;
  bool _versionLoaded = false;

  AppUpdateNotifier({
    required AppUpdateService service,
    required LocalStorage storage,
    required bool Function() autoCheckEnabled,
    DateTime Function()? clock,
  })  : _service = service,
        _storage = storage,
        _autoCheckEnabled = autoCheckEnabled,
        _clock = clock ?? DateTime.now,
        super(const AppUpdateState()) {
    loadCurrentVersion();
  }

  Future<void> loadCurrentVersion() async {
    if (_versionLoaded) return;
    _versionLoaded = true;
    final info = await _service.getAppVersionInfo();
    if (!mounted) return;
    state = state.copyWith(
      currentVersion: info.versionName,
      currentVersionCode: info.versionCode,
    );
  }

  Future<void> checkForUpdate({bool manual = false}) async {
    if (state.status == AppUpdateStatus.checking ||
        state.status == AppUpdateStatus.downloading) {
      return;
    }

    if (!manual) {
      if (!_autoCheckEnabled()) return;
      if (Platform.environment.containsKey('FLUTTER_TEST') &&
          !_service.hasCustomHttpClient) {
        return;
      }
      final lastCheck = _storage.loadLastUpdateCheckAt();
      final nowSec = _clock().millisecondsSinceEpoch ~/ 1000;
      if (lastCheck > 0 &&
          nowSec - lastCheck < UpdateConstants.autoCheckCooldown.inSeconds) {
        return;
      }
    }

    final platformInfo = await _service.getAppVersionInfo();
    if (!mounted) return;
    state = state.copyWith(
      status: manual ? AppUpdateStatus.checking : state.status,
      currentVersion: platformInfo.versionName,
      currentVersionCode: platformInfo.versionCode,
      clearErrorMessage: true,
    );

    try {
      final update = await _service.checkForUpdate(platformInfo: platformInfo);
      final nowSec = _clock().millisecondsSinceEpoch ~/ 1000;
      await _storage.saveLastUpdateCheckAt(nowSec);
      if (!mounted) return;

      if (update == null) {
        state = state.copyWith(
          status: manual ? AppUpdateStatus.upToDate : AppUpdateStatus.idle,
          clearUpdateInfo: true,
        );
        return;
      }

      if (!manual) {
        final skipped = _storage.loadSkippedUpdateVersion();
        if (skipped.isNotEmpty && skipped == update.latestVersion.normalized) {
          state = state.copyWith(
            status: AppUpdateStatus.idle,
            clearUpdateInfo: true,
          );
          return;
        }
      }

      state = state.copyWith(
        status: AppUpdateStatus.available,
        updateInfo: update,
        totalBytes: update.asset?.sizeBytes ?? 0,
        receivedBytes: 0,
        clearDownloadedFilePath: true,
        clearErrorMessage: true,
      );
    } catch (e) {
      if (!mounted) return;
      if (!manual) {
        state = state.copyWith(status: AppUpdateStatus.idle);
        return;
      }
      state = state.copyWith(
        status: AppUpdateStatus.error,
        errorMessage: _friendlyError(e),
      );
    }
  }

  Future<void> skipCurrentUpdate() async {
    final version = state.updateInfo?.latestVersion.normalized;
    if (version != null && version.isNotEmpty) {
      await _storage.saveSkippedUpdateVersion(version);
    }
    if (!mounted) return;
    state = state.copyWith(
      status: AppUpdateStatus.idle,
      clearUpdateInfo: true,
      clearDownloadedFilePath: true,
      clearErrorMessage: true,
    );
  }

  Future<void> startDownloadAndInstall() async {
    final info = state.updateInfo;
    final asset = info?.asset;
    if (asset == null) {
      state = state.copyWith(
        status: AppUpdateStatus.error,
        errorMessage:
            'No compatible APK asset found for this device. Please open GitHub Releases.',
      );
      return;
    }

    final token = CancelToken();
    _cancelToken = token;
    state = state.copyWith(
      status: AppUpdateStatus.downloading,
      receivedBytes: 0,
      totalBytes: asset.sizeBytes,
      clearErrorMessage: true,
    );

    try {
      final filePath = await _service.downloadUpdate(
        asset,
        cancelToken: token,
        onProgress: (received, total) {
          if (!mounted) return;
          state = state.copyWith(
            status: AppUpdateStatus.downloading,
            receivedBytes: received,
            totalBytes: total > 0 ? total : asset.sizeBytes,
          );
        },
      );
      if (!mounted) return;

      final canInstall = await _service.canRequestPackageInstalls();
      if (!mounted) return;
      if (!canInstall) {
        state = state.copyWith(
          status: AppUpdateStatus.permissionRequired,
          downloadedFilePath: filePath,
        );
        return;
      }

      final launched = await _service.installDownloadedApk(filePath);
      if (!mounted) return;
      state = state.copyWith(
        status: launched
            ? AppUpdateStatus.readyToInstall
            : AppUpdateStatus.error,
        downloadedFilePath: filePath,
        errorMessage: launched
            ? null
            : 'Could not launch Android package installer.',
      );
    } on DioException catch (e) {
      if (!mounted) return;
      if (CancelToken.isCancel(e)) {
        state = state.copyWith(
          status: AppUpdateStatus.available,
          receivedBytes: 0,
          clearErrorMessage: true,
        );
        return;
      }
      state = state.copyWith(
        status: AppUpdateStatus.error,
        errorMessage: _friendlyError(e),
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        status: AppUpdateStatus.error,
        errorMessage: _friendlyError(e),
      );
    } finally {
      _cancelToken = null;
    }
  }

  void cancelDownload() {
    _cancelToken?.cancel();
    _cancelToken = null;
  }

  Future<void> openUnknownSourcesSettings() {
    return _service.openUnknownSourcesSettings();
  }

  Future<void> installReadyApk() async {
    final path = state.downloadedFilePath;
    if (path == null || path.isEmpty || !File(path).existsSync()) {
      state = state.copyWith(
        status: AppUpdateStatus.available,
        clearDownloadedFilePath: true,
      );
      return;
    }

    final canInstall = await _service.canRequestPackageInstalls();
    if (!mounted) return;
    if (!canInstall) {
      state = state.copyWith(status: AppUpdateStatus.permissionRequired);
      return;
    }

    final launched = await _service.installDownloadedApk(path);
    if (!mounted) return;
    state = state.copyWith(
      status:
          launched ? AppUpdateStatus.readyToInstall : AppUpdateStatus.error,
      errorMessage:
          launched ? null : 'Could not launch Android package installer.',
    );
  }

  void dismissDialog() {
    if (state.status == AppUpdateStatus.downloading) return;
    if (state.status == AppUpdateStatus.upToDate ||
        state.status == AppUpdateStatus.error) {
      state = state.copyWith(
        status: AppUpdateStatus.idle,
        clearErrorMessage: true,
      );
    }
  }

  String _friendlyError(Object e) {
    if (e is DioException) {
      final code = e.response?.statusCode;
      if (code == 403) {
        return 'GitHub API rate limit reached. Try again later or open GitHub Releases.';
      }
      if (code == 404) {
        return 'No published release found on GitHub yet.';
      }
      return e.message ?? 'Network error while checking for updates.';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }
}

final appUpdateProvider =
    StateNotifierProvider<AppUpdateNotifier, AppUpdateState>((ref) {
  return AppUpdateNotifier(
    service: ref.watch(appUpdateServiceProvider),
    storage: ref.watch(localStorageProvider),
    autoCheckEnabled: () => ref.read(settingsProvider).autoCheckUpdates,
  );
});
