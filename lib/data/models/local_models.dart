import '../../core/theme/app_theme.dart';

enum ReaderMode { vertical, ltr, rtl }

enum BlacklistedBehavior { blur, hide }

enum PreferredTitle { english, japanese }

class AppSettings {
  final AppThemeOption themeOption;
  final ReaderMode readerMode;
  final BlacklistedBehavior blacklistedBehavior;
  final PreferredTitle preferredTitle;
  final int preferredImageServerIndex;
  final int preferredThumbServerIndex;
  final int perPage;
  final String customOfflineDir;

  const AppSettings({
    this.themeOption = AppThemeOption.amoled,
    this.readerMode = ReaderMode.ltr,
    this.blacklistedBehavior = BlacklistedBehavior.blur,
    this.preferredTitle = PreferredTitle.english,
    this.preferredImageServerIndex = 0,
    this.preferredThumbServerIndex = 0,
    this.perPage = 25,
    this.customOfflineDir = '',
  });

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      themeOption: AppThemeOption.values.firstWhere(
        (e) => e.name == json['themeOption'],
        orElse: () => AppThemeOption.amoled,
      ),
      readerMode: ReaderMode.values.firstWhere(
        (e) => e.name == json['readerMode'],
        orElse: () => ReaderMode.ltr,
      ),
      blacklistedBehavior: BlacklistedBehavior.values.firstWhere(
        (e) => e.name == json['blacklistedBehavior'],
        orElse: () => BlacklistedBehavior.blur,
      ),
      preferredTitle: PreferredTitle.values.firstWhere(
        (e) => e.name == json['preferredTitle'],
        orElse: () => PreferredTitle.english,
      ),
      preferredImageServerIndex:
          (json['preferredImageServerIndex'] as num?)?.toInt() ?? 0,
      preferredThumbServerIndex:
          (json['preferredThumbServerIndex'] as num?)?.toInt() ?? 0,
      perPage: (json['perPage'] as num?)?.toInt() ?? 25,
      customOfflineDir: json['customOfflineDir'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'themeOption': themeOption.name,
        'readerMode': readerMode.name,
        'blacklistedBehavior': blacklistedBehavior.name,
        'preferredTitle': preferredTitle.name,
        'preferredImageServerIndex': preferredImageServerIndex,
        'preferredThumbServerIndex': preferredThumbServerIndex,
        'perPage': perPage,
        'customOfflineDir': customOfflineDir,
      };

  AppSettings copyWith({
    AppThemeOption? themeOption,
    ReaderMode? readerMode,
    BlacklistedBehavior? blacklistedBehavior,
    PreferredTitle? preferredTitle,
    int? preferredImageServerIndex,
    int? preferredThumbServerIndex,
    int? perPage,
    String? customOfflineDir,
  }) {
    return AppSettings(
      themeOption: themeOption ?? this.themeOption,
      readerMode: readerMode ?? this.readerMode,
      blacklistedBehavior: blacklistedBehavior ?? this.blacklistedBehavior,
      preferredTitle: preferredTitle ?? this.preferredTitle,
      preferredImageServerIndex:
          preferredImageServerIndex ?? this.preferredImageServerIndex,
      preferredThumbServerIndex:
          preferredThumbServerIndex ?? this.preferredThumbServerIndex,
      perPage: perPage ?? this.perPage,
      customOfflineDir: customOfflineDir ?? this.customOfflineDir,
    );
  }
}

class ReadingHistoryItem {
  final int galleryId;
  final String mediaId;
  final String title;
  final String thumbnail;
  final String localCoverPath;
  final int numPages;
  final int lastPage;
  final int readAt;

  const ReadingHistoryItem({
    required this.galleryId,
    required this.mediaId,
    required this.title,
    required this.thumbnail,
    this.localCoverPath = '',
    required this.numPages,
    required this.lastPage,
    required this.readAt,
  });

  factory ReadingHistoryItem.fromJson(Map<String, dynamic> json) {
    return ReadingHistoryItem(
      galleryId: (json['galleryId'] as num?)?.toInt() ?? 0,
      mediaId: json['mediaId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      thumbnail: json['thumbnail'] as String? ?? '',
      localCoverPath: json['localCoverPath'] as String? ?? '',
      numPages: (json['numPages'] as num?)?.toInt() ?? 0,
      lastPage: (json['lastPage'] as num?)?.toInt() ?? 0,
      readAt: (json['readAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'galleryId': galleryId,
        'mediaId': mediaId,
        'title': title,
        'thumbnail': thumbnail,
        'localCoverPath': localCoverPath,
        'numPages': numPages,
        'lastPage': lastPage,
        'readAt': readAt,
      };
}

class OfflineGallery {
  final int id;
  final String mediaId;
  final String title;
  final String thumbnail;
  final String coverPath;
  final List<String> pagePaths;
  final int totalBytes;
  final int downloadedAt;

  const OfflineGallery({
    required this.id,
    required this.mediaId,
    required this.title,
    this.thumbnail = '',
    required this.coverPath,
    required this.pagePaths,
    required this.totalBytes,
    required this.downloadedAt,
  });

  factory OfflineGallery.fromJson(Map<String, dynamic> json) {
    return OfflineGallery(
      id: (json['id'] as num?)?.toInt() ?? 0,
      mediaId: json['mediaId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      thumbnail: json['thumbnail'] as String? ?? '',
      coverPath: json['coverPath'] as String? ?? '',
      pagePaths: ((json['pagePaths'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      totalBytes: (json['totalBytes'] as num?)?.toInt() ?? 0,
      downloadedAt: (json['downloadedAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mediaId': mediaId,
        'title': title,
        'thumbnail': thumbnail,
        'coverPath': coverPath,
        'pagePaths': pagePaths,
        'totalBytes': totalBytes,
        'downloadedAt': downloadedAt,
      };
}
