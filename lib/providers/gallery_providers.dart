import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage/local_storage.dart';
import '../data/api/favorites_blacklist_api.dart';
import '../data/api/gallery_api.dart';
import '../data/models/blacklist.dart';
import '../data/models/gallery.dart';
import '../data/models/local_models.dart';
import '../data/models/pagination.dart';
import '../data/services/offline_download_service.dart';
import 'auth_providers.dart';
import 'core_providers.dart';

final popularGalleriesProvider =
    FutureProvider<List<GalleryListItem>>((ref) async {
  return ref.watch(galleryApiProvider).getPopularGalleries();
});

class PaginatedGalleriesState {
  final List<GalleryListItem> items;
  final int page;
  final int numPages;
  final int? total;
  final bool isLoading;
  final String? error;

  const PaginatedGalleriesState({
    this.items = const [],
    this.page = 1,
    this.numPages = 1,
    this.total,
    this.isLoading = false,
    this.error,
  });

  PaginatedGalleriesState copyWith({
    List<GalleryListItem>? items,
    int? page,
    int? numPages,
    int? total,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return PaginatedGalleriesState(
      items: items ?? this.items,
      page: page ?? this.page,
      numPages: numPages ?? this.numPages,
      total: total ?? this.total,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class LatestGalleriesNotifier extends StateNotifier<PaginatedGalleriesState> {
  final GalleryApi _api;
  final int _perPage;

  LatestGalleriesNotifier(this._api, this._perPage)
      : super(const PaginatedGalleriesState(isLoading: true)) {
    loadPage(1);
  }

  Future<void> loadPage(int page) async {
    state = state.copyWith(isLoading: true, page: page, clearError: true);
    try {
      final resp = await _api.getGalleries(page: page, perPage: _perPage);
      state = PaginatedGalleriesState(
        items: resp.result,
        page: page,
        numPages: resp.numPages,
        total: resp.total,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final latestGalleriesProvider =
    StateNotifierProvider<LatestGalleriesNotifier, PaginatedGalleriesState>(
        (ref) {
  final perPage = ref.watch(settingsProvider).perPage;
  return LatestGalleriesNotifier(ref.watch(galleryApiProvider), perPage);
});

class SearchState {
  final String query;
  final String sort;
  final int page;
  final int numPages;
  final int? total;
  final List<GalleryListItem> items;
  final bool isLoading;
  final bool hasSearched;
  final String? error;

  const SearchState({
    this.query = '',
    this.sort = 'date',
    this.page = 1,
    this.numPages = 1,
    this.total,
    this.items = const [],
    this.isLoading = false,
    this.hasSearched = false,
    this.error,
  });

  SearchState copyWith({
    String? query,
    String? sort,
    int? page,
    int? numPages,
    int? total,
    List<GalleryListItem>? items,
    bool? isLoading,
    bool? hasSearched,
    String? error,
    bool clearError = false,
  }) {
    return SearchState(
      query: query ?? this.query,
      sort: sort ?? this.sort,
      page: page ?? this.page,
      numPages: numPages ?? this.numPages,
      total: total ?? this.total,
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      hasSearched: hasSearched ?? this.hasSearched,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SearchNotifier extends StateNotifier<SearchState> {
  final GalleryApi _api;
  final LocalStorage _storage;

  SearchNotifier(this._api, this._storage) : super(const SearchState());

  Future<void> search({
    String? query,
    String? sort,
    int page = 1,
  }) async {
    final q = (query ?? state.query).trim();
    final s = sort ?? state.sort;
    if (q.isEmpty) {
      state = state.copyWith(
        query: '',
        sort: s,
        items: const [],
        hasSearched: false,
        clearError: true,
      );
      return;
    }
    state = state.copyWith(
      query: q,
      sort: s,
      page: page,
      isLoading: true,
      hasSearched: true,
      clearError: true,
    );
    await _storage.addSearchQuery(q);
    try {
      final resp = await _api.search(query: q, sort: s, page: page);
      state = state.copyWith(
        items: resp.result,
        numPages: resp.numPages,
        total: resp.total,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clear() {
    state = const SearchState();
  }
}

final searchProvider =
    StateNotifierProvider<SearchNotifier, SearchState>((ref) {
  return SearchNotifier(
    ref.watch(galleryApiProvider),
    ref.watch(localStorageProvider),
  );
});

final galleryDetailProvider =
    FutureProvider.autoDispose.family<GalleryDetail, int>((ref, id) async {
  return ref.watch(galleryApiProvider).getGallery(
        id,
        include: 'comments,related,favorite,suggestions',
      );
});

class FavoritesState {
  final List<GalleryListItem> items;
  final String query;
  final int page;
  final int numPages;
  final int? total;
  final bool isLoading;
  final String? error;

  const FavoritesState({
    this.items = const [],
    this.query = '',
    this.page = 1,
    this.numPages = 1,
    this.total,
    this.isLoading = false,
    this.error,
  });

  FavoritesState copyWith({
    List<GalleryListItem>? items,
    String? query,
    int? page,
    int? numPages,
    int? total,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return FavoritesState(
      items: items ?? this.items,
      query: query ?? this.query,
      page: page ?? this.page,
      numPages: numPages ?? this.numPages,
      total: total ?? this.total,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class FavoritesNotifier extends StateNotifier<FavoritesState> {
  final FavoritesBlacklistApi _api;
  final bool _isAuth;

  FavoritesNotifier(this._api, this._isAuth) : super(const FavoritesState()) {
    if (_isAuth) {
      load(page: 1);
    }
  }

  Future<void> load({String? query, int page = 1}) async {
    if (!_isAuth) return;
    final q = query ?? state.query;
    state = state.copyWith(
      query: q,
      page: page,
      isLoading: true,
      clearError: true,
    );
    try {
      final PaginatedResponse<GalleryListItem> resp =
          await _api.getFavorites(query: q, page: page);
      state = state.copyWith(
        items: resp.result,
        numPages: resp.numPages,
        total: resp.total,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, FavoritesState>((ref) {
  final auth = ref.watch(authProvider);
  return FavoritesNotifier(
    ref.watch(favoritesBlacklistApiProvider),
    auth.isAuthenticated,
  );
});

class BlacklistState {
  final List<BlacklistedTag> tags;
  final bool isLoading;
  final String? error;

  const BlacklistState({
    this.tags = const [],
    this.isLoading = false,
    this.error,
  });

  Set<int> get ids => tags.map((e) => e.id).toSet();
}

class BlacklistNotifier extends StateNotifier<BlacklistState> {
  final FavoritesBlacklistApi _api;
  final bool _isAuth;

  BlacklistNotifier(this._api, this._isAuth) : super(const BlacklistState()) {
    if (_isAuth) load();
  }

  Future<void> load() async {
    if (!_isAuth) return;
    state = BlacklistState(tags: state.tags, isLoading: true);
    try {
      final resp = await _api.getBlacklist();
      state = BlacklistState(tags: resp.tags, isLoading: false);
    } catch (e) {
      state = BlacklistState(
        tags: state.tags,
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> addTag(int tagId) async {
    await _api.updateBlacklist(added: [tagId]);
    await load();
  }

  Future<void> removeTag(int tagId) async {
    await _api.updateBlacklist(removed: [tagId]);
    await load();
  }
}

final blacklistProvider =
    StateNotifierProvider<BlacklistNotifier, BlacklistState>((ref) {
  final auth = ref.watch(authProvider);
  return BlacklistNotifier(
    ref.watch(favoritesBlacklistApiProvider),
    auth.isAuthenticated,
  );
});

class ReadingHistoryNotifier extends StateNotifier<List<ReadingHistoryItem>> {
  final LocalStorage _storage;

  ReadingHistoryNotifier(this._storage) : super(_storage.loadReadingHistory());

  Future<void> record({
    required int galleryId,
    required String mediaId,
    required String title,
    required String thumbnail,
    String? localCoverPath,
    required int numPages,
    required int lastPage,
  }) async {
    ReadingHistoryItem? existing;
    for (final entry in state) {
      if (entry.galleryId == galleryId) {
        existing = entry;
        break;
      }
    }
    final resolvedThumbnail =
        thumbnail.isNotEmpty ? thumbnail : (existing?.thumbnail ?? '');
    final incomingLocal = localCoverPath ?? '';
    final resolvedLocalCover = incomingLocal.isNotEmpty
        ? incomingLocal
        : (existing?.localCoverPath ?? '');
    final item = ReadingHistoryItem(
      galleryId: galleryId,
      mediaId: mediaId,
      title: title,
      thumbnail: resolvedThumbnail,
      localCoverPath: resolvedLocalCover,
      numPages: numPages,
      lastPage: lastPage,
      readAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
    await _storage.upsertReadingHistory(item);
    state = _storage.loadReadingHistory();
  }

  Future<void> updateLocalCoverPath(int galleryId, String newCoverPath) async {
    final existingList = _storage.loadReadingHistory();
    ReadingHistoryItem? target;
    for (final item in existingList) {
      if (item.galleryId == galleryId) {
        target = item;
        break;
      }
    }
    if (target == null) return;
    final updated = ReadingHistoryItem(
      galleryId: target.galleryId,
      mediaId: target.mediaId,
      title: target.title,
      thumbnail: target.thumbnail,
      localCoverPath: newCoverPath,
      numPages: target.numPages,
      lastPage: target.lastPage,
      readAt: target.readAt,
    );
    await _storage.upsertReadingHistory(updated);
    state = _storage.loadReadingHistory();
  }

  Future<void> remove(int galleryId) async {
    await _storage.removeReadingHistoryItem(galleryId);
    state = _storage.loadReadingHistory();
  }

  Future<void> clear() async {
    await _storage.clearReadingHistory();
    state = const [];
  }
}

final readingHistoryProvider =
    StateNotifierProvider<ReadingHistoryNotifier, List<ReadingHistoryItem>>(
        (ref) {
  return ReadingHistoryNotifier(ref.watch(localStorageProvider));
});

class DownloadProgress {
  final int completed;
  final int total;

  const DownloadProgress(this.completed, this.total);

  double get fraction => total > 0 ? completed / total : 0;
}

class OfflineDownloadsState {
  final List<OfflineGallery> items;
  final Map<int, DownloadProgress> active;

  const OfflineDownloadsState({
    this.items = const [],
    this.active = const {},
  });

  OfflineGallery? find(int galleryId) {
    for (final item in items) {
      if (item.id == galleryId) return item;
    }
    return null;
  }
}

class OfflineDownloadsNotifier extends StateNotifier<OfflineDownloadsState> {
  final LocalStorage _storage;
  final OfflineDownloadService _service;
  final Map<int, CancelToken> _cancelTokens = {};

  OfflineDownloadsNotifier(this._storage, this._service)
      : super(OfflineDownloadsState(items: _storage.loadOfflineGalleries()));

  Future<void> startDownload(
    GalleryDetail gallery, {
    int preferredThumbIndex = 0,
    int preferredImageIndex = 0,
  }) async {
    if (state.active.containsKey(gallery.id)) return;
    final token = CancelToken();
    _cancelTokens[gallery.id] = token;
    state = OfflineDownloadsState(
      items: state.items,
      active: {...state.active, gallery.id: DownloadProgress(0, gallery.numPages)},
    );

    try {
      final offline = await _service.downloadGallery(
        gallery,
        cancelToken: token,
        preferredThumbIndex: preferredThumbIndex,
        preferredImageIndex: preferredImageIndex,
        onProgress: (done, total) {
          final nextActive = Map<int, DownloadProgress>.from(state.active);
          nextActive[gallery.id] = DownloadProgress(done, total);
          state = OfflineDownloadsState(items: state.items, active: nextActive);
        },
      );
      final nextItems = List<OfflineGallery>.from(state.items)
        ..removeWhere((e) => e.id == gallery.id)
        ..insert(0, offline);
      await _storage.saveOfflineGalleries(nextItems);
      final nextActive = Map<int, DownloadProgress>.from(state.active)
        ..remove(gallery.id);
      state = OfflineDownloadsState(items: nextItems, active: nextActive);
    } catch (e) {
      final nextActive = Map<int, DownloadProgress>.from(state.active)
        ..remove(gallery.id);
      state = OfflineDownloadsState(items: state.items, active: nextActive);
      rethrow;
    } finally {
      _cancelTokens.remove(gallery.id);
    }
  }

  void cancelDownload(int galleryId) {
    _cancelTokens[galleryId]?.cancel();
    _cancelTokens.remove(galleryId);
  }

  Future<void> deleteOffline(int galleryId) async {
    final existing = state.find(galleryId);
    await _service.deleteGalleryFiles(
      galleryId,
      coverPath: existing?.coverPath,
    );
    final nextItems = List<OfflineGallery>.from(state.items)
      ..removeWhere((e) => e.id == galleryId);
    await _storage.saveOfflineGalleries(nextItems);
    state = OfflineDownloadsState(items: nextItems, active: state.active);
  }

  Future<int> migrateLegacyDownloads({
    Future<void> Function(int galleryId, String newCoverPath)? onMigratedCover,
  }) async {
    final legacyItems = state.items
        .where((g) => OfflineDownloadService.isLegacyInternalPath(g.coverPath))
        .toList();
    return _migrateItems(legacyItems, onMigratedCover: onMigratedCover);
  }

  Future<int> migrateAllDownloadsToCurrentRoot({
    Future<void> Function(int galleryId, String newCoverPath)? onMigratedCover,
  }) async {
    final targetRoot = await _service.getPublicOfflineRoot();
    final movable = state.items
        .where(
          (g) => !OfflineDownloadService.isInsideDirectory(
            g.coverPath,
            targetRoot.path,
          ),
        )
        .toList();
    return _migrateItems(movable, onMigratedCover: onMigratedCover);
  }

  Future<int> _migrateItems(
    List<OfflineGallery> itemsToMove, {
    Future<void> Function(int galleryId, String newCoverPath)? onMigratedCover,
  }) async {
    if (itemsToMove.isEmpty) return 0;

    final granted = await _service.ensureStoragePermission();
    if (!granted) {
      throw Exception(
        'Storage permission is required to move offline galleries to ${_service.currentDisplayPath}',
      );
    }

    var currentItems = List<OfflineGallery>.from(state.items);
    var moved = 0;
    for (final g in itemsToMove) {
      final migrated = await _service.migrateGalleryToCurrentRoot(g);
      currentItems = currentItems
          .map((item) => item.id == migrated.id ? migrated : item)
          .toList();
      await _storage.saveOfflineGalleries(currentItems);
      state = OfflineDownloadsState(items: currentItems, active: state.active);
      if (onMigratedCover != null) {
        await onMigratedCover(migrated.id, migrated.coverPath);
      }
      moved++;
    }
    return moved;
  }
}

final offlineDownloadsProvider =
    StateNotifierProvider<OfflineDownloadsNotifier, OfflineDownloadsState>(
        (ref) {
  return OfflineDownloadsNotifier(
    ref.watch(localStorageProvider),
    ref.watch(offlineDownloadServiceProvider),
  );
});

final activeOfflineRootPathProvider = FutureProvider<String>((ref) async {
  final customDir = ref.watch(
    settingsProvider.select((s) => s.customOfflineDir),
  );
  if (customDir.trim().isNotEmpty) {
    return customDir.trim();
  }
  try {
    final root =
        await ref.watch(offlineDownloadServiceProvider).getPublicOfflineRoot();
    return root.path;
  } catch (_) {
    return '';
  }
});
