import 'gallery.dart';

class UserPublic {
  final int id;
  final String username;
  final String slug;
  final String avatarUrl;
  final bool isSuperuser;
  final bool isStaff;
  final List<String> roles;

  const UserPublic({
    required this.id,
    required this.username,
    required this.slug,
    required this.avatarUrl,
    this.isSuperuser = false,
    this.isStaff = false,
    this.roles = const [],
  });

  factory UserPublic.fromJson(Map<String, dynamic> json) {
    return UserPublic(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String? ?? 'Unknown',
      slug: json['slug'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String? ?? '',
      isSuperuser: json['is_superuser'] as bool? ?? false,
      isStaff: json['is_staff'] as bool? ?? false,
      roles: ((json['roles'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class UserInfo {
  final int id;
  final String username;
  final String slug;
  final String avatarUrl;
  final String theme;
  final bool isStaff;
  final bool isSuperuser;
  final List<String> roles;
  final List<String> permissions;

  const UserInfo({
    required this.id,
    required this.username,
    required this.slug,
    required this.avatarUrl,
    this.theme = 'black',
    this.isStaff = false,
    this.isSuperuser = false,
    this.roles = const [],
    this.permissions = const [],
  });

  factory UserInfo.fromJson(Map<String, dynamic> json) {
    return UserInfo(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String? ?? '',
      theme: json['theme'] as String? ?? 'black',
      isStaff: json['is_staff'] as bool? ?? false,
      isSuperuser: json['is_superuser'] as bool? ?? false,
      roles: ((json['roles'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      permissions: ((json['permissions'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class UserMe {
  final int id;
  final String username;
  final String slug;
  final String avatarUrl;
  final String theme;
  final bool isStaff;
  final bool isSuperuser;
  final List<String> roles;
  final List<String> permissions;
  final String about;
  final String favoriteTags;
  final String? email;

  const UserMe({
    required this.id,
    required this.username,
    required this.slug,
    required this.avatarUrl,
    this.theme = 'black',
    this.isStaff = false,
    this.isSuperuser = false,
    this.roles = const [],
    this.permissions = const [],
    this.about = '',
    this.favoriteTags = '',
    this.email,
  });

  factory UserMe.fromJson(Map<String, dynamic> json) {
    return UserMe(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String? ?? '',
      theme: json['theme'] as String? ?? 'black',
      isStaff: json['is_staff'] as bool? ?? false,
      isSuperuser: json['is_superuser'] as bool? ?? false,
      roles: ((json['roles'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      permissions: ((json['permissions'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      about: json['about'] as String? ?? '',
      favoriteTags: json['favorite_tags'] as String? ?? '',
      email: json['email'] as String?,
    );
  }
}

class RecentFavorite {
  final int id;
  final String mediaId;
  final String thumbnail;
  final int thumbnailWidth;
  final int thumbnailHeight;
  final String englishTitle;
  final String? japaneseTitle;
  final int numPages;
  final List<int> tagIds;

  const RecentFavorite({
    required this.id,
    required this.mediaId,
    required this.thumbnail,
    required this.thumbnailWidth,
    required this.thumbnailHeight,
    required this.englishTitle,
    this.japaneseTitle,
    this.numPages = 0,
    this.tagIds = const [],
  });

  factory RecentFavorite.fromJson(Map<String, dynamic> json) {
    return RecentFavorite(
      id: (json['id'] as num?)?.toInt() ?? 0,
      mediaId: json['media_id']?.toString() ?? '',
      thumbnail: json['thumbnail'] as String? ?? '',
      thumbnailWidth: (json['thumbnail_width'] as num?)?.toInt() ?? 250,
      thumbnailHeight: (json['thumbnail_height'] as num?)?.toInt() ?? 350,
      englishTitle: json['english_title'] as String? ?? '',
      japaneseTitle: json['japanese_title'] as String?,
      numPages: (json['num_pages'] as num?)?.toInt() ?? 0,
      tagIds: ((json['tag_ids'] as List<dynamic>?) ?? const [])
          .map((e) => (e as num).toInt())
          .toList(),
    );
  }

  GalleryListItem toGalleryListItem() {
    return GalleryListItem(
      id: id,
      mediaId: mediaId,
      englishTitle: englishTitle,
      japaneseTitle: japaneseTitle,
      thumbnail: thumbnail,
      thumbnailWidth: thumbnailWidth,
      thumbnailHeight: thumbnailHeight,
      numPages: numPages,
      numFavorites: 0,
      tagIds: tagIds,
      blacklisted: false,
    );
  }
}

List<String> parseFavoriteTags(String raw) {
  if (raw.trim().isEmpty) return const [];
  final seen = <String>{};
  final result = <String>[];
  for (final token in raw.split(RegExp(r'[,;\r\n]+'))) {
    var cleaned = token.trim();
    if (cleaned.startsWith('#')) {
      cleaned = cleaned.substring(1).trim();
    }
    if (cleaned.isEmpty) continue;
    final key = cleaned.toLowerCase();
    if (seen.add(key)) {
      result.add(cleaned);
    }
  }
  return result;
}

String formatFavoriteTagSearchQuery(String tag) {
  final trimmed = tag.trim();
  if (trimmed.isEmpty) return trimmed;
  if (trimmed.contains(' ') &&
      !trimmed.contains(':') &&
      !trimmed.contains('"')) {
    return '"$trimmed"';
  }
  return trimmed;
}

class RecentComment {
  final int id;
  final int galleryId;
  final String body;
  final int postDate;
  final String galleryTitle;

  const RecentComment({
    required this.id,
    required this.galleryId,
    required this.body,
    required this.postDate,
    required this.galleryTitle,
  });

  factory RecentComment.fromJson(Map<String, dynamic> json) {
    return RecentComment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      galleryId: (json['gallery_id'] as num?)?.toInt() ?? 0,
      body: json['body'] as String? ?? '',
      postDate: (json['post_date'] as num?)?.toInt() ?? 0,
      galleryTitle: json['gallery_title'] as String? ?? '',
    );
  }
}

class UserProfile {
  final int id;
  final String username;
  final String slug;
  final String avatarUrl;
  final bool isSuperuser;
  final bool isStaff;
  final List<String> roles;
  final int dateJoined;
  final String about;
  final String favoriteTags;
  final List<RecentFavorite> recentFavorites;
  final List<RecentComment> recentComments;

  const UserProfile({
    required this.id,
    required this.username,
    required this.slug,
    required this.avatarUrl,
    this.isSuperuser = false,
    this.isStaff = false,
    this.roles = const [],
    required this.dateJoined,
    this.about = '',
    this.favoriteTags = '',
    this.recentFavorites = const [],
    this.recentComments = const [],
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String? ?? '',
      isSuperuser: json['is_superuser'] as bool? ?? false,
      isStaff: json['is_staff'] as bool? ?? false,
      roles: ((json['roles'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      dateJoined: (json['date_joined'] as num?)?.toInt() ?? 0,
      about: json['about'] as String? ?? '',
      favoriteTags: json['favorite_tags'] as String? ?? '',
      recentFavorites: ((json['recent_favorites'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(RecentFavorite.fromJson)
          .toList(),
      recentComments: ((json['recent_comments'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(RecentComment.fromJson)
          .toList(),
    );
  }
}

class UpdateProfileRequest {
  final String? username;
  final String? email;
  final String? about;
  final String? favoriteTags;
  final String? theme;
  final String? currentPassword;
  final String? newPassword;
  final String? defaultAvatar;

  const UpdateProfileRequest({
    this.username,
    this.email,
    this.about,
    this.favoriteTags,
    this.theme,
    this.currentPassword,
    this.newPassword,
    this.defaultAvatar,
  });

  Map<String, dynamic> toJson() {
    return {
      if (username != null) 'username': username,
      if (email != null) 'email': email,
      if (about != null) 'about': about,
      if (favoriteTags != null) 'favorite_tags': favoriteTags,
      if (theme != null) 'theme': theme,
      if (currentPassword != null && currentPassword!.isNotEmpty)
        'current_password': currentPassword,
      if (newPassword != null && newPassword!.isNotEmpty)
        'new_password': newPassword,
      if (defaultAvatar != null) 'default_avatar': defaultAvatar,
    };
  }
}

class UpdateProfileResponse {
  final bool success;
  final String username;
  final String? email;
  final String avatarUrl;
  final String about;
  final String favoriteTags;
  final String theme;

  const UpdateProfileResponse({
    required this.success,
    required this.username,
    this.email,
    required this.avatarUrl,
    this.about = '',
    this.favoriteTags = '',
    this.theme = 'black',
  });

  factory UpdateProfileResponse.fromJson(Map<String, dynamic> json) {
    return UpdateProfileResponse(
      success: json['success'] as bool? ?? false,
      username: json['username'] as String? ?? '',
      email: json['email'] as String?,
      avatarUrl: json['avatar_url'] as String? ?? '',
      about: json['about'] as String? ?? '',
      favoriteTags: json['favorite_tags'] as String? ?? '',
      theme: json['theme'] as String? ?? 'black',
    );
  }
}

class ApiKeyListItem {
  final String id;
  final String keyPrefix;
  final String name;
  final int createdAt;
  final int? lastUsedAt;

  const ApiKeyListItem({
    required this.id,
    required this.keyPrefix,
    required this.name,
    required this.createdAt,
    this.lastUsedAt,
  });

  factory ApiKeyListItem.fromJson(Map<String, dynamic> json) {
    return ApiKeyListItem(
      id: json['id']?.toString() ?? '',
      keyPrefix: json['key_prefix'] as String? ?? '',
      name: json['name'] as String? ?? '',
      createdAt: (json['created_at'] as num?)?.toInt() ?? 0,
      lastUsedAt: (json['last_used_at'] as num?)?.toInt(),
    );
  }
}

class ApiKeyCreateResponse {
  final String id;
  final String key;
  final String name;

  const ApiKeyCreateResponse({
    required this.id,
    required this.key,
    required this.name,
  });

  factory ApiKeyCreateResponse.fromJson(Map<String, dynamic> json) {
    return ApiKeyCreateResponse(
      id: json['id']?.toString() ?? '',
      key: json['key'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }
}
