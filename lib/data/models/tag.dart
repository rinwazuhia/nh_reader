class TagLink {
  final int? id;
  final String service;
  final String label;
  final String url;
  final String handle;

  const TagLink({
    this.id,
    required this.service,
    required this.label,
    required this.url,
    required this.handle,
  });

  factory TagLink.fromJson(Map<String, dynamic> json) {
    return TagLink(
      id: (json['id'] as num?)?.toInt(),
      service: json['service'] as String? ?? '',
      label: json['label'] as String? ?? '',
      url: json['url'] as String? ?? '',
      handle: json['handle'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'service': service,
        'label': label,
        'url': url,
        'handle': handle,
      };
}

class TagModel {
  final int id;
  final String type;
  final String name;
  final String slug;
  final String url;
  final int count;
  final String? description;
  final bool? isCommunity;
  final String? pendingDescribeId;
  final List<TagLink>? links;

  const TagModel({
    required this.id,
    required this.type,
    required this.name,
    required this.slug,
    required this.url,
    required this.count,
    this.description,
    this.isCommunity,
    this.pendingDescribeId,
    this.links,
  });

  factory TagModel.fromJson(Map<String, dynamic> json) {
    return TagModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: json['type'] as String? ?? 'tag',
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      url: json['url'] as String? ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
      description: json['description'] as String?,
      isCommunity: json['is_community'] as bool?,
      pendingDescribeId: json['pending_describe_id'] as String?,
      links: json['links'] is List
          ? (json['links'] as List)
              .whereType<Map<String, dynamic>>()
              .map(TagLink.fromJson)
              .toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'name': name,
        'slug': slug,
        'url': url,
        'count': count,
        if (description != null) 'description': description,
        if (isCommunity != null) 'is_community': isCommunity,
        if (pendingDescribeId != null)
          'pending_describe_id': pendingDescribeId,
        if (links != null) 'links': links!.map((e) => e.toJson()).toList(),
      };
}

class TagPaginatedResponse {
  final List<TagModel> result;
  final int numPages;
  final int perPage;
  final int? total;
  final Map<String, List<int>?>? alphabet;

  const TagPaginatedResponse({
    required this.result,
    required this.numPages,
    required this.perPage,
    this.total,
    this.alphabet,
  });

  int? firstPageForLetter(String letter) {
    final range = alphabet?[letter];
    if (range == null || range.isEmpty) return null;
    return range.first;
  }

  bool letterContainsPage(String letter, int page) {
    final range = alphabet?[letter];
    if (range == null || range.isEmpty) return false;
    final start = range.first;
    final end = range.length > 1 ? range.last : start;
    return page >= start && page <= end;
  }

  factory TagPaginatedResponse.fromJson(Map<String, dynamic> json) {
    Map<String, List<int>?>? parsedAlphabet;
    final rawAlphabet = json['alphabet'];
    if (rawAlphabet is Map) {
      parsedAlphabet = {};
      for (final entry in rawAlphabet.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if (value is List) {
          final nums = value
              .whereType<num>()
              .map((n) => n.toInt())
              .toList(growable: false);
          parsedAlphabet[key] = nums.isEmpty ? null : nums;
        } else {
          parsedAlphabet[key] = null;
        }
      }
    }

    return TagPaginatedResponse(
      result: ((json['result'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TagModel.fromJson)
          .toList(),
      numPages: (json['num_pages'] as num?)?.toInt() ?? 1,
      perPage: (json['per_page'] as num?)?.toInt() ?? 25,
      total: (json['total'] as num?)?.toInt(),
      alphabet: parsedAlphabet,
    );
  }
}
