import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/cdn_manager.dart';
import '../models/gallery.dart';
import '../models/local_models.dart';

class OfflineDownloadService {
  static const MethodChannel _storageChannel = MethodChannel(
    'com.nhreader.nh_reader/storage',
  );
  static const String publicFolderDisplayPath = 'Download/NH Reader';

  final CdnManager cdnManager;
  final Future<Directory> Function()? _publicRootProvider;
  final Future<Directory> Function()? _legacyRootProvider;
  final Future<bool> Function()? _ensurePermissionProvider;
  final String Function()? _customOfflineDirProvider;
  final Future<String?> Function()? _pickDirectoryProvider;
  final Future<String> Function()? _internalStorageRootProvider;
  final Dio _downloadDio;

  OfflineDownloadService({
    required this.cdnManager,
    Future<Directory> Function()? publicRootProvider,
    Future<Directory> Function()? legacyRootProvider,
    Future<bool> Function()? ensurePermissionProvider,
    String Function()? customOfflineDirProvider,
    Future<String?> Function()? pickDirectoryProvider,
    Future<String> Function()? internalStorageRootProvider,
  })  : _publicRootProvider = publicRootProvider,
        _legacyRootProvider = legacyRootProvider,
        _ensurePermissionProvider = ensurePermissionProvider,
        _customOfflineDirProvider = customOfflineDirProvider,
        _pickDirectoryProvider = pickDirectoryProvider,
        _internalStorageRootProvider = internalStorageRootProvider,
        _downloadDio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 45),
            headers: {'User-Agent': ApiConstants.userAgent},
          ),
        );

  static bool isLegacyInternalPath(String path) {
    if (path.isEmpty) return false;
    final normalized = path.replaceAll('\\', '/');
    return normalized.contains('/app_flutter/downloads/');
  }

  static String formatDisplayPath(String customDir) {
    final trimmed = customDir.trim();
    if (trimmed.isEmpty) return publicFolderDisplayPath;
    var normalized = trimmed.replaceAll('\\', '/');
    while (normalized.length > 1 && normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    const primaryPrefix = '/storage/emulated/0/';
    if (normalized.startsWith(primaryPrefix)) {
      return normalized.substring(primaryPrefix.length);
    }
    if (normalized == '/storage/emulated/0') {
      return 'Internal Storage';
    }
    return trimmed;
  }

  static bool isInsideDirectory(String filePath, String rootDirPath) {
    if (filePath.isEmpty || rootDirPath.isEmpty) return false;
    final normalizedFile = filePath.replaceAll('\\', '/');
    var normalizedRoot = rootDirPath.replaceAll('\\', '/');
    while (normalizedRoot.length > 1 && normalizedRoot.endsWith('/')) {
      normalizedRoot = normalizedRoot.substring(0, normalizedRoot.length - 1);
    }
    if (normalizedRoot.isEmpty) return false;
    return normalizedFile.startsWith('$normalizedRoot/');
  }

  static bool isOutsideActiveFolder(
    String filePath, {
    required String customOfflineDir,
    String? resolvedActiveRoot,
  }) {
    if (filePath.isEmpty) return false;
    if (resolvedActiveRoot != null && resolvedActiveRoot.isNotEmpty) {
      return !isInsideDirectory(filePath, resolvedActiveRoot);
    }
    final trimmedCustom = customOfflineDir.trim();
    if (trimmedCustom.isNotEmpty) {
      return !isInsideDirectory(filePath, trimmedCustom);
    }
    return isLegacyInternalPath(filePath);
  }

  static String _normalizeDirPath(String path) {
    var normalized = path.replaceAll('\\', '/');
    while (normalized.length > 1 && normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  static String _baseName(String path) {
    final normalized = path.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    return idx == -1 ? normalized : normalized.substring(idx + 1);
  }

  bool get hasCustomPickDirectoryProvider => _pickDirectoryProvider != null;

  String get currentDisplayPath =>
      formatDisplayPath(_customOfflineDirProvider?.call() ?? '');

  Future<String> getInternalStorageRootPath() async {
    if (_internalStorageRootProvider != null) {
      return _internalStorageRootProvider();
    }
    if (Platform.isAndroid) {
      try {
        final dir =
            await _storageChannel.invokeMethod<String>('getInternalStorageDir');
        if (dir != null && dir.trim().isNotEmpty) {
          return dir.trim();
        }
      } catch (_) {}
      return '/storage/emulated/0';
    }
    return (await getPublicOfflineRoot()).parent.path;
  }

  Future<bool> ensureStoragePermission() async {
    if (_ensurePermissionProvider != null) {
      return _ensurePermissionProvider();
    }
    if (!Platform.isAndroid) return true;
    final granted =
        await _storageChannel.invokeMethod<bool>('ensureStoragePermission');
    return granted == true;
  }

  Future<String?> pickOfflineDirectory() async {
    if (_pickDirectoryProvider != null) {
      return _pickDirectoryProvider();
    }
    if (!Platform.isAndroid) return null;
    try {
      return await _storageChannel.invokeMethod<String>('pickDirectory');
    } on PlatformException catch (e) {
      throw Exception(e.message ?? 'Could not select folder');
    }
  }

  Future<Directory> getPublicOfflineRoot() async {
    if (_publicRootProvider != null) {
      return _publicRootProvider();
    }
    final custom = _customOfflineDirProvider?.call().trim() ?? '';
    if (custom.isNotEmpty) {
      return Directory(custom);
    }
    if (Platform.isAndroid) {
      String? downloadsPath;
      try {
        downloadsPath =
            await _storageChannel.invokeMethod<String>('getPublicDownloadsDir');
      } catch (_) {}
      final base = (downloadsPath != null && downloadsPath.trim().isNotEmpty)
          ? downloadsPath.trim()
          : '/storage/emulated/0/Download';
      return Directory('$base/NH Reader');
    }
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      Directory? downloads;
      try {
        downloads = await getDownloadsDirectory();
      } catch (_) {}
      final base = downloads ?? await getApplicationDocumentsDirectory();
      return Directory('${base.path}${Platform.pathSeparator}NH Reader');
    }
    final docDir = await getApplicationDocumentsDirectory();
    return Directory('${docDir.path}${Platform.pathSeparator}NH Reader');
  }

  Future<Directory> _getLegacyOfflineRoot() async {
    if (_legacyRootProvider != null) {
      return _legacyRootProvider();
    }
    final docDir = await getApplicationDocumentsDirectory();
    return Directory('${docDir.path}${Platform.pathSeparator}downloads');
  }

  Future<void> _ensureNoMediaFile(Directory rootDir) async {
    if (!await rootDir.exists()) {
      await rootDir.create(recursive: true);
    }
    final noMedia = File('${rootDir.path}${Platform.pathSeparator}.nomedia');
    if (!await noMedia.exists()) {
      await noMedia.create();
    }
  }

  Future<Directory> _galleryDir(int galleryId) async {
    final root = await getPublicOfflineRoot();
    await _ensureNoMediaFile(root);
    final dir = Directory('${root.path}${Platform.pathSeparator}$galleryId');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> _downloadWithMirrors(
    List<String> urls,
    String targetPath,
    CancelToken cancelToken,
  ) async {
    Object? lastError;
    for (final url in urls) {
      try {
        await _downloadDio.download(
          url,
          targetPath,
          cancelToken: cancelToken,
        );
        return targetPath;
      } on DioException catch (e) {
        if (CancelToken.isCancel(e)) rethrow;
        lastError = e;
      } catch (e) {
        lastError = e;
      }
    }
    throw lastError ?? Exception('Failed to download from all CDN mirrors');
  }

  String _extFromPath(String path) {
    final idx = path.lastIndexOf('.');
    if (idx != -1 && idx < path.length - 1) {
      final ext = path.substring(idx + 1).toLowerCase();
      if (ext.length <= 5) return ext;
    }
    return 'webp';
  }

  Future<OfflineGallery> downloadGallery(
    GalleryDetail gallery, {
    required void Function(int completed, int total) onProgress,
    required CancelToken cancelToken,
    int preferredThumbIndex = 0,
    int preferredImageIndex = 0,
  }) async {
    final granted = await ensureStoragePermission();
    if (!granted) {
      throw Exception(
        'Storage permission is required to save offline galleries to $currentDisplayPath',
      );
    }

    final dir = await _galleryDir(gallery.id);
    int totalBytes = 0;

    final coverExt = _extFromPath(gallery.thumbnail.path);
    final coverFile =
        '${dir.path}${Platform.pathSeparator}cover.$coverExt';
    final pagePaths = <String>[];
    final pages = gallery.pages;

    try {
      await _downloadWithMirrors(
        cdnManager.thumbCandidates(
          gallery.thumbnail.path,
          preferredIndex: preferredThumbIndex,
        ),
        coverFile,
        cancelToken,
      );
      totalBytes += await File(coverFile).length();

      onProgress(0, pages.length);

      for (var i = 0; i < pages.length; i++) {
        if (cancelToken.isCancelled) {
          throw DioException(
            requestOptions: RequestOptions(path: ''),
            type: DioExceptionType.cancel,
          );
        }
        final page = pages[i];
        final ext = _extFromPath(page.path);
        final target =
            '${dir.path}${Platform.pathSeparator}page_${page.number}.$ext';
        await _downloadWithMirrors(
          cdnManager.imageCandidates(
            page.path,
            preferredIndex: preferredImageIndex,
          ),
          target,
          cancelToken,
        );
        totalBytes += await File(target).length();
        pagePaths.add(target);
        onProgress(i + 1, pages.length);
      }
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) {
        try {
          if (await dir.exists()) {
            await dir.delete(recursive: true);
          }
        } catch (_) {}
      }
      rethrow;
    }

    return OfflineGallery(
      id: gallery.id,
      mediaId: gallery.mediaId,
      title: gallery.title.english.isNotEmpty
          ? gallery.title.english
          : gallery.title.pretty,
      thumbnail: gallery.thumbnail.path,
      coverPath: coverFile,
      pagePaths: pagePaths,
      totalBytes: totalBytes,
      downloadedAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
  }

  Future<OfflineGallery> migrateGalleryToCurrentRoot(
    OfflineGallery gallery,
  ) async {
    final granted = await ensureStoragePermission();
    if (!granted) {
      throw Exception(
        'Storage permission is required to move offline galleries to $currentDisplayPath',
      );
    }

    final root = await getPublicOfflineRoot();
    final alreadyInRoot = isInsideDirectory(gallery.coverPath, root.path) &&
        gallery.pagePaths.every((p) => isInsideDirectory(p, root.path));
    if (alreadyInRoot) {
      await _ensureNoMediaFile(root);
      return gallery;
    }

    final targetDir = await _galleryDir(gallery.id);
    final normalizedTargetDir = _normalizeDirPath(targetDir.path);
    int totalBytes = 0;
    String newCoverPath = gallery.coverPath;

    if (gallery.coverPath.isNotEmpty) {
      final srcCover = File(gallery.coverPath);
      if (await srcCover.exists()) {
        final destCover =
            '${targetDir.path}${Platform.pathSeparator}${_baseName(gallery.coverPath)}';
        if (_normalizeDirPath(srcCover.path) != _normalizeDirPath(destCover)) {
          await srcCover.copy(destCover);
        }
        totalBytes += await File(destCover).length();
        newCoverPath = destCover;
      }
    }

    final newPagePaths = <String>[];
    for (var i = 0; i < gallery.pagePaths.length; i++) {
      final srcPath = gallery.pagePaths[i];
      final srcFile = File(srcPath);
      if (await srcFile.exists()) {
        final destPath =
            '${targetDir.path}${Platform.pathSeparator}${_baseName(srcPath)}';
        if (_normalizeDirPath(srcFile.path) != _normalizeDirPath(destPath)) {
          await srcFile.copy(destPath);
        }
        totalBytes += await File(destPath).length();
        newPagePaths.add(destPath);
      } else {
        newPagePaths.add(srcPath);
      }
    }

    // Delete previous folder only after all copies succeed.
    if (gallery.coverPath.isNotEmpty) {
      final oldParent = File(gallery.coverPath).parent;
      if (_baseName(oldParent.path) == '${gallery.id}' &&
          _normalizeDirPath(oldParent.path) != normalizedTargetDir &&
          await oldParent.exists()) {
        await oldParent.delete(recursive: true);
      }
    }

    try {
      final legacyRoot = await _getLegacyOfflineRoot();
      final legacyDir =
          Directory('${legacyRoot.path}${Platform.pathSeparator}${gallery.id}');
      if (_normalizeDirPath(legacyDir.path) != normalizedTargetDir &&
          await legacyDir.exists()) {
        await legacyDir.delete(recursive: true);
      }
    } catch (_) {}

    return OfflineGallery(
      id: gallery.id,
      mediaId: gallery.mediaId,
      title: gallery.title,
      thumbnail: gallery.thumbnail,
      coverPath: newCoverPath,
      pagePaths: newPagePaths,
      totalBytes: totalBytes > 0 ? totalBytes : gallery.totalBytes,
      downloadedAt: gallery.downloadedAt,
    );
  }

  Future<OfflineGallery> migrateLegacyGallery(OfflineGallery gallery) {
    return migrateGalleryToCurrentRoot(gallery);
  }

  Future<void> deleteGalleryFiles(int galleryId, {String? coverPath}) async {
    try {
      final publicRoot = await getPublicOfflineRoot();
      final publicDir =
          Directory('${publicRoot.path}${Platform.pathSeparator}$galleryId');
      if (await publicDir.exists()) {
        await publicDir.delete(recursive: true);
      }
    } catch (_) {}

    try {
      final legacyRoot = await _getLegacyOfflineRoot();
      final legacyDir =
          Directory('${legacyRoot.path}${Platform.pathSeparator}$galleryId');
      if (await legacyDir.exists()) {
        await legacyDir.delete(recursive: true);
      }
    } catch (_) {}

    if (coverPath != null && coverPath.isNotEmpty) {
      try {
        final parent = File(coverPath).parent;
        if (_baseName(parent.path) == '$galleryId' && await parent.exists()) {
          await parent.delete(recursive: true);
        }
      } catch (_) {}
    }
  }
}
