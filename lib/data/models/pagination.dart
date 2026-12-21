class PaginatedResponse<T> {
  final List<T> result;
  final int numPages;
  final int perPage;
  final int? total;

  const PaginatedResponse({
    required this.result,
    required this.numPages,
    required this.perPage,
    this.total,
  });

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) itemParser,
  ) {
    final rawList = (json['result'] as List<dynamic>?) ?? const [];
    return PaginatedResponse<T>(
      result: rawList
          .whereType<Map<String, dynamic>>()
          .map(itemParser)
          .toList(),
      numPages: (json['num_pages'] as num?)?.toInt() ?? 1,
      perPage: (json['per_page'] as num?)?.toInt() ?? 25,
      total: (json['total'] as num?)?.toInt(),
    );
  }
}
