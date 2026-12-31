class AppVersion implements Comparable<AppVersion> {
  final int major;
  final int minor;
  final int patch;
  final String raw;

  const AppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    required this.raw,
  });

  String get normalized => '$major.$minor.$patch';

  static AppVersion? tryParse(String raw) {
    var cleaned = raw.trim();
    if (cleaned.isEmpty) return null;
    if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
      cleaned = cleaned.substring(1);
    }
    final plusIdx = cleaned.indexOf('+');
    if (plusIdx >= 0) {
      cleaned = cleaned.substring(0, plusIdx);
    }
    final dashIdx = cleaned.indexOf('-');
    if (dashIdx >= 0) {
      cleaned = cleaned.substring(0, dashIdx);
    }
    final match = RegExp(r'^(\d+)\.(\d+)(?:\.(\d+))?$').firstMatch(cleaned);
    if (match == null) return null;

    final major = int.tryParse(match.group(1) ?? '');
    final minor = int.tryParse(match.group(2) ?? '');
    final patch = int.tryParse(match.group(3) ?? '0');
    if (major == null || minor == null || patch == null) return null;

    return AppVersion(
      major: major,
      minor: minor,
      patch: patch,
      raw: raw.trim(),
    );
  }

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  String toString() => normalized;
}

class AppPlatformInfo {
  final String versionName;
  final int versionCode;
  final List<String> supportedAbis;

  const AppPlatformInfo({
    required this.versionName,
    required this.versionCode,
    this.supportedAbis = const [],
  });
}

class ReleaseAsset {
  final String name;
  final String downloadUrl;
  final int sizeBytes;
  final String contentType;

  const ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.sizeBytes,
    this.contentType = '',
  });

  factory ReleaseAsset.fromJson(Map<String, dynamic> json) {
    return ReleaseAsset(
      name: json['name'] as String? ?? '',
      downloadUrl: json['browser_download_url'] as String? ?? '',
      sizeBytes: (json['size'] as num?)?.toInt() ?? 0,
      contentType: json['content_type'] as String? ?? '',
    );
  }
}

class AppUpdateInfo {
  final AppVersion currentVersion;
  final AppVersion latestVersion;
  final String tagName;
  final String releaseName;
  final String changelog;
  final String htmlUrl;
  final String? publishedAt;
  final ReleaseAsset? asset;

  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.tagName,
    required this.releaseName,
    required this.changelog,
    required this.htmlUrl,
    this.publishedAt,
    this.asset,
  });
}

enum AppUpdateStatus {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  permissionRequired,
  readyToInstall,
  error,
}

class AppUpdateState {
  final AppUpdateStatus status;
  final String currentVersion;
  final int currentVersionCode;
  final AppUpdateInfo? updateInfo;
  final int receivedBytes;
  final int totalBytes;
  final String? downloadedFilePath;
  final String? errorMessage;

  const AppUpdateState({
    this.status = AppUpdateStatus.idle,
    this.currentVersion = '1.0.0',
    this.currentVersionCode = 1,
    this.updateInfo,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.downloadedFilePath,
    this.errorMessage,
  });

  double get progress {
    if (totalBytes <= 0) return 0.0;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  AppUpdateState copyWith({
    AppUpdateStatus? status,
    String? currentVersion,
    int? currentVersionCode,
    AppUpdateInfo? updateInfo,
    bool clearUpdateInfo = false,
    int? receivedBytes,
    int? totalBytes,
    String? downloadedFilePath,
    bool clearDownloadedFilePath = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return AppUpdateState(
      status: status ?? this.status,
      currentVersion: currentVersion ?? this.currentVersion,
      currentVersionCode: currentVersionCode ?? this.currentVersionCode,
      updateInfo: clearUpdateInfo ? null : (updateInfo ?? this.updateInfo),
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      downloadedFilePath: clearDownloadedFilePath
          ? null
          : (downloadedFilePath ?? this.downloadedFilePath),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
