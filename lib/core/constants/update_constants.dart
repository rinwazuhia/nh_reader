class UpdateConstants {
  UpdateConstants._();

  static const String githubOwner = 'rinwazuhia';
  static const String githubRepo = 'nh_reader';
  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';
  static const String releasesPageUrl =
      'https://github.com/$githubOwner/$githubRepo/releases';
  static const String updaterChannel = 'com.nhreader.nh_reader/updater';
  static const Duration autoCheckCooldown = Duration(hours: 6);
  static const String fallbackVersionName = '1.0.0';
  static const int fallbackVersionCode = 1;
}
