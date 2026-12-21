import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/cdn_manager.dart';
import '../core/network/dio_client.dart';
import '../core/storage/auth_storage.dart';
import '../core/storage/local_storage.dart';
import '../data/api/auth_api.dart';
import '../data/api/comment_api.dart';
import '../data/api/community_api.dart';
import '../data/api/config_api.dart';
import '../data/api/favorites_blacklist_api.dart';
import '../data/api/gallery_api.dart';
import '../data/api/tag_api.dart';
import '../data/api/user_api.dart';
import '../data/models/cdn_config.dart';
import '../data/models/local_models.dart';
import '../data/services/offline_download_service.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final localStorageProvider = Provider<LocalStorage>((ref) {
  return LocalStorage(ref.watch(sharedPreferencesProvider));
});

final authStorageProvider = Provider<AuthStorage>((ref) => AuthStorage());

final cdnManagerProvider = Provider<CdnManager>((ref) => CdnManager());

final dioClientProvider = Provider<DioClient>((ref) {
  return DioClient(authStorage: ref.watch(authStorageProvider));
});

final configApiProvider =
    Provider<ConfigApi>((ref) => ConfigApi(ref.watch(dioClientProvider)));
final galleryApiProvider =
    Provider<GalleryApi>((ref) => GalleryApi(ref.watch(dioClientProvider)));
final tagApiProvider =
    Provider<TagApi>((ref) => TagApi(ref.watch(dioClientProvider)));
final commentApiProvider =
    Provider<CommentApi>((ref) => CommentApi(ref.watch(dioClientProvider)));
final authApiProvider =
    Provider<AuthApi>((ref) => AuthApi(ref.watch(dioClientProvider)));
final userApiProvider =
    Provider<UserApi>((ref) => UserApi(ref.watch(dioClientProvider)));
final favoritesBlacklistApiProvider = Provider<FavoritesBlacklistApi>(
  (ref) => FavoritesBlacklistApi(ref.watch(dioClientProvider)),
);
final communityApiProvider = Provider<CommunityApi>(
    (ref) => CommunityApi(ref.watch(dioClientProvider)));

final offlineDownloadServiceProvider = Provider<OfflineDownloadService>(
  (ref) => OfflineDownloadService(
    cdnManager: ref.watch(cdnManagerProvider),
    customOfflineDirProvider: () =>
        ref.read(settingsProvider).customOfflineDir,
  ),
);

final appConfigProvider = FutureProvider<AppConfig?>((ref) async {
  try {
    final config = await ref.watch(configApiProvider).getConfig();
    ref.read(cdnManagerProvider).updateServers(
          imageServers: config.imageServers,
          thumbServers: config.thumbServers,
        );
    return config;
  } catch (_) {
    return null;
  }
});

class SettingsNotifier extends StateNotifier<AppSettings> {
  final LocalStorage _storage;

  SettingsNotifier(this._storage) : super(_storage.loadSettings());

  Future<void> update(AppSettings next) async {
    state = next;
    await _storage.saveSettings(next);
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>(
  (ref) => SettingsNotifier(ref.watch(localStorageProvider)),
);
