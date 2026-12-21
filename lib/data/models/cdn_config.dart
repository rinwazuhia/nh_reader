class ApiRootInfo {
  final String version;
  final String message;

  const ApiRootInfo({required this.version, required this.message});

  factory ApiRootInfo.fromJson(Map<String, dynamic> json) {
    return ApiRootInfo(
      version: json['version'] as String? ?? '2.0.0',
      message: json['message'] as String? ?? '',
    );
  }
}

class CdnConfig {
  final List<String> imageServers;
  final List<String> thumbServers;

  const CdnConfig({
    required this.imageServers,
    required this.thumbServers,
  });

  factory CdnConfig.fromJson(Map<String, dynamic> json) {
    return CdnConfig(
      imageServers: ((json['image_servers'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      thumbServers: ((json['thumb_servers'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class AnnouncementLink {
  final String text;
  final String url;

  const AnnouncementLink({required this.text, required this.url});

  factory AnnouncementLink.fromJson(Map<String, dynamic> json) {
    return AnnouncementLink(
      text: json['text'] as String? ?? '',
      url: json['url'] as String? ?? '',
    );
  }
}

class Announcement {
  final String message;
  final List<AnnouncementLink> links;

  const Announcement({required this.message, this.links = const []});

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      message: json['message'] as String? ?? '',
      links: ((json['links'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AnnouncementLink.fromJson)
          .toList(),
    );
  }
}

class AppConfig {
  final List<String> imageServers;
  final List<String> thumbServers;
  final Announcement? announcement;

  const AppConfig({
    required this.imageServers,
    required this.thumbServers,
    this.announcement,
  });

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    return AppConfig(
      imageServers: ((json['image_servers'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      thumbServers: ((json['thumb_servers'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      announcement: json['announcement'] is Map<String, dynamic>
          ? Announcement.fromJson(json['announcement'] as Map<String, dynamic>)
          : null,
    );
  }
}

class PoWChallenge {
  final String challenge;
  final int difficulty;

  const PoWChallenge({required this.challenge, required this.difficulty});

  factory PoWChallenge.fromJson(Map<String, dynamic> json) {
    return PoWChallenge(
      challenge: json['challenge'] as String? ?? '',
      difficulty: (json['difficulty'] as num?)?.toInt() ?? 0,
    );
  }
}

class CaptchaInfo {
  final String provider;
  final String siteKey;

  const CaptchaInfo({required this.provider, required this.siteKey});

  factory CaptchaInfo.fromJson(Map<String, dynamic> json) {
    return CaptchaInfo(
      provider: json['provider'] as String? ?? '',
      siteKey: json['site_key'] as String? ?? '',
    );
  }
}
