import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/api/tag_api.dart';
import '../data/models/gallery.dart';
import '../data/models/pagination.dart';
import '../data/models/tag.dart';
import 'core_providers.dart';

class TagsQuery {
  final String tagType;
  final String sort;
  final int page;

  const TagsQuery({
    required this.tagType,
    this.sort = 'popular',
    this.page = 1,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TagsQuery &&
          other.tagType == tagType &&
          other.sort == sort &&
          other.page == page;

  @override
  int get hashCode => Object.hash(tagType, sort, page);
}

final tagsByTypeProvider =
    FutureProvider.autoDispose.family<TagPaginatedResponse, TagsQuery>(
        (ref, query) async {
  return ref.watch(tagApiProvider).getTagsByType(
        query.tagType,
        sort: query.sort,
        page: query.page,
        perPage: 40,
      );
});

class TaggedGalleriesQuery {
  final int tagId;
  final String sort;
  final int page;

  const TaggedGalleriesQuery({
    required this.tagId,
    this.sort = 'date',
    this.page = 1,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaggedGalleriesQuery &&
          other.tagId == tagId &&
          other.sort == sort &&
          other.page == page;

  @override
  int get hashCode => Object.hash(tagId, sort, page);
}

final taggedGalleriesProvider = FutureProvider.autoDispose
    .family<PaginatedResponse<GalleryListItem>, TaggedGalleriesQuery>(
        (ref, query) async {
  return ref.watch(galleryApiProvider).getGalleriesByTag(
        tagId: query.tagId,
        sort: query.sort,
        page: query.page,
        perPage: 25,
      );
});

class TagSlugQuery {
  final String type;
  final String slug;

  const TagSlugQuery(this.type, this.slug);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TagSlugQuery && other.type == type && other.slug == slug;

  @override
  int get hashCode => Object.hash(type, slug);
}

final tagDetailProvider = FutureProvider.autoDispose
    .family<TagModel, TagSlugQuery>((ref, query) async {
  return ref.watch(tagApiProvider).getTagBySlug(query.type, query.slug);
});

Future<List<TagModel>> searchTagsAutocomplete(
  TagApi api,
  String query, {
  String? type,
}) {
  if (query.trim().isEmpty) return Future.value(const []);
  return api.searchTags(type: type, query: query.trim(), limit: 15);
}
