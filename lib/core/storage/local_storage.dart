import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/local_models.dart';

class LocalStorage {
  static const _keySettings = 'nh_app_settings';
  static const _keySearchHistory = 'nh_search_history';
  static const _keyReadingHistory = 'nh_reading_history';
  static const _keyOfflineGalleries = 'nh_offline_galleries';
  static const _keyLastUpdateCheckAt = 'nh_last_update_check_at';
  static const _keySkippedUpdateVersion = 'nh_skipped_update_version';

  final SharedPreferences _prefs;

  LocalStorage(this._prefs);

  AppSettings loadSettings() {
    final raw = _prefs.getString(_keySettings);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_keySettings, jsonEncode(settings.toJson()));
  }

  List<String> loadSearchHistory() {
    return List<String>.from(_prefs.getStringList(_keySearchHistory) ?? []);
  }

  Future<void> addSearchQuery(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final list = loadSearchHistory()..remove(trimmed);
    list.insert(0, trimmed);
    if (list.length > 30) {
      list.removeRange(30, list.length);
    }
    await _prefs.setStringList(_keySearchHistory, list);
  }

  Future<void> removeSearchQuery(String query) async {
    final list = loadSearchHistory()..remove(query);
    await _prefs.setStringList(_keySearchHistory, list);
  }

  Future<void> clearSearchHistory() async {
    await _prefs.remove(_keySearchHistory);
  }

  List<ReadingHistoryItem> loadReadingHistory() {
    final rawList = _prefs.getStringList(_keyReadingHistory) ?? [];
    final items = <ReadingHistoryItem>[];
    for (final raw in rawList) {
      try {
        items.add(
          ReadingHistoryItem.fromJson(jsonDecode(raw) as Map<String, dynamic>),
        );
      } catch (_) {}
    }
    return items;
  }

  Future<void> upsertReadingHistory(ReadingHistoryItem item) async {
    final items = loadReadingHistory()
      ..removeWhere((e) => e.galleryId == item.galleryId);
    items.insert(0, item);
    if (items.length > 100) {
      items.removeRange(100, items.length);
    }
    await _prefs.setStringList(
      _keyReadingHistory,
      items.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }

  Future<void> removeReadingHistoryItem(int galleryId) async {
    final items = loadReadingHistory()
      ..removeWhere((e) => e.galleryId == galleryId);
    await _prefs.setStringList(
      _keyReadingHistory,
      items.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }

  Future<void> clearReadingHistory() async {
    await _prefs.remove(_keyReadingHistory);
  }

  List<OfflineGallery> loadOfflineGalleries() {
    final rawList = _prefs.getStringList(_keyOfflineGalleries) ?? [];
    final items = <OfflineGallery>[];
    for (final raw in rawList) {
      try {
        items.add(
          OfflineGallery.fromJson(jsonDecode(raw) as Map<String, dynamic>),
        );
      } catch (_) {}
    }
    return items;
  }

  Future<void> saveOfflineGalleries(List<OfflineGallery> items) async {
    await _prefs.setStringList(
      _keyOfflineGalleries,
      items.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }

  int loadLastUpdateCheckAt() {
    return _prefs.getInt(_keyLastUpdateCheckAt) ?? 0;
  }

  Future<void> saveLastUpdateCheckAt(int unixSeconds) async {
    await _prefs.setInt(_keyLastUpdateCheckAt, unixSeconds);
  }

  String loadSkippedUpdateVersion() {
    return _prefs.getString(_keySkippedUpdateVersion) ?? '';
  }

  Future<void> saveSkippedUpdateVersion(String version) async {
    await _prefs.setString(_keySkippedUpdateVersion, version.trim());
  }

  Future<void> clearSkippedUpdateVersion() async {
    await _prefs.remove(_keySkippedUpdateVersion);
  }
}
