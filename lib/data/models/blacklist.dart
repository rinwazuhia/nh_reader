class BlacklistedTag {
  final int id;
  final String type;
  final String name;
  final String slug;
  final int count;

  const BlacklistedTag({
    required this.id,
    required this.type,
    required this.name,
    required this.slug,
    required this.count,
  });

  factory BlacklistedTag.fromJson(Map<String, dynamic> json) {
    return BlacklistedTag(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: json['type'] as String? ?? 'tag',
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class BlacklistListResponse {
  final List<BlacklistedTag> tags;
  final int count;

  const BlacklistListResponse({required this.tags, required this.count});

  factory BlacklistListResponse.fromJson(Map<String, dynamic> json) {
    return BlacklistListResponse(
      tags: ((json['tags'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(BlacklistedTag.fromJson)
          .toList(),
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class BlacklistResponse {
  final bool success;
  final int count;

  const BlacklistResponse({required this.success, required this.count});

  factory BlacklistResponse.fromJson(Map<String, dynamic> json) {
    return BlacklistResponse(
      success: json['success'] as bool? ?? false,
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}
