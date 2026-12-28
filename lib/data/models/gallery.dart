import 'comment.dart';
import 'community.dart';
import 'local_models.dart';
import 'tag.dart';

class GalleryListItem {
  final int id;
  final String mediaId;
  final String englishTitle;
  final String? japaneseTitle;
  final String thumbnail;
  final int thumbnailWidth;
  final int thumbnailHeight;
  final int numPages;
  final int numFavorites;
  final List<int> tagIds;
  final bool blacklisted;
  final GallerySuggestionRef? suggestion;

  const GalleryListItem({
    required this.id,
    required this.mediaId,
    required this.englishTitle,
    this.japaneseTitle,
    required this.thumbnail,
    required this.thumbnailWidth,
    required this.thumbnailHeight,
    required this.numPages,
    required this.numFavorites,
    required this.tagIds,
    required this.blacklisted,
    this.suggestion,
  });

  String displayTitle(PreferredTitle preference) {
    final jp = japaneseTitle?.trim() ?? '';
    if (preference == PreferredTitle.japanese && jp.isNotEmpty) {
      return jp;
    }
    return englishTitle;
  }

  factory GalleryListItem.fromJson(Map<String, dynamic> json) {
    return GalleryListItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      mediaId: json['media_id']?.toString() ?? '',
      englishTitle: json['english_title'] as String? ?? 'Untitled',
      japaneseTitle: json['japanese_title'] as String?,
      thumbnail: json['thumbnail'] as String? ?? '',
      thumbnailWidth: (json['thumbnail_width'] as num?)?.toInt() ?? 250,
      thumbnailHeight: (json['thumbnail_height'] as num?)?.toInt() ?? 350,
      numPages: (json['num_pages'] as num?)?.toInt() ?? 0,
      numFavorites: (json['num_favorites'] as num?)?.toInt() ?? 0,
      tagIds: ((json['tag_ids'] as List<dynamic>?) ?? const [])
          .map((e) => (e as num).toInt())
          .toList(),
      blacklisted: json['blacklisted'] as bool? ?? false,
      suggestion: json['suggestion'] is Map<String, dynamic>
          ? GallerySuggestionRef.fromJson(
              json['suggestion'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'media_id': mediaId,
        'english_title': englishTitle,
        'japanese_title': japaneseTitle,
        'thumbnail': thumbnail,
        'thumbnail_width': thumbnailWidth,
        'thumbnail_height': thumbnailHeight,
        'num_pages': numPages,
        'num_favorites': numFavorites,
        'tag_ids': tagIds,
        'blacklisted': blacklisted,
      };
}

class GalleryTitle {
  final String english;
  final String? japanese;
  final String pretty;

  const GalleryTitle({
    required this.english,
    this.japanese,
    required this.pretty,
  });

  factory GalleryTitle.fromJson(Map<String, dynamic> json) {
    return GalleryTitle(
      english: json['english'] as String? ?? '',
      japanese: json['japanese'] as String?,
      pretty: json['pretty'] as String? ?? json['english'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'english': english,
        'japanese': japanese,
        'pretty': pretty,
      };
}

class CoverInfo {
  final String path;
  final int width;
  final int height;

  const CoverInfo({
    required this.path,
    required this.width,
    required this.height,
  });

  factory CoverInfo.fromJson(Map<String, dynamic> json) {
    return CoverInfo(
      path: json['path'] as String? ?? '',
      width: (json['width'] as num?)?.toInt() ?? 350,
      height: (json['height'] as num?)?.toInt() ?? 500,
    );
  }

  Map<String, dynamic> toJson() => {
        'path': path,
        'width': width,
        'height': height,
      };
}

class PageInfo {
  final int number;
  final String path;
  final int width;
  final int height;
  final String thumbnail;
  final int thumbnailWidth;
  final int thumbnailHeight;

  const PageInfo({
    required this.number,
    required this.path,
    required this.width,
    required this.height,
    required this.thumbnail,
    required this.thumbnailWidth,
    required this.thumbnailHeight,
  });

  factory PageInfo.fromJson(Map<String, dynamic> json) {
    return PageInfo(
      number: (json['number'] as num?)?.toInt() ?? 1,
      path: json['path'] as String? ?? '',
      width: (json['width'] as num?)?.toInt() ?? 1280,
      height: (json['height'] as num?)?.toInt() ?? 1800,
      thumbnail: json['thumbnail'] as String? ?? '',
      thumbnailWidth: (json['thumbnail_width'] as num?)?.toInt() ?? 200,
      thumbnailHeight: (json['thumbnail_height'] as num?)?.toInt() ?? 280,
    );
  }

  Map<String, dynamic> toJson() => {
        'number': number,
        'path': path,
        'width': width,
        'height': height,
        'thumbnail': thumbnail,
        'thumbnail_width': thumbnailWidth,
        'thumbnail_height': thumbnailHeight,
      };
}

class GalleryDetail {
  final int id;
  final String mediaId;
  final GalleryTitle title;
  final CoverInfo cover;
  final CoverInfo thumbnail;
  final String scanlator;
  final int uploadDate;
  final List<TagModel> tags;
  final int numPages;
  final int numFavorites;
  final List<PageInfo> pages;
  final List<CommentModel>? comments;
  final int? commentCount;
  final List<GalleryListItem>? related;
  final bool? isFavorited;
  final GallerySuggestionsBundle? suggestions;

  const GalleryDetail({
    required this.id,
    required this.mediaId,
    required this.title,
    required this.cover,
    required this.thumbnail,
    required this.scanlator,
    required this.uploadDate,
    required this.tags,
    required this.numPages,
    required this.numFavorites,
    required this.pages,
    this.comments,
    this.commentCount,
    this.related,
    this.isFavorited,
    this.suggestions,
  });

  factory GalleryDetail.fromJson(Map<String, dynamic> json) {
    return GalleryDetail(
      id: (json['id'] as num?)?.toInt() ?? 0,
      mediaId: json['media_id']?.toString() ?? '',
      title: GalleryTitle.fromJson(
        (json['title'] as Map<String, dynamic>?) ?? const {},
      ),
      cover: CoverInfo.fromJson(
        (json['cover'] as Map<String, dynamic>?) ?? const {},
      ),
      thumbnail: CoverInfo.fromJson(
        (json['thumbnail'] as Map<String, dynamic>?) ?? const {},
      ),
      scanlator: json['scanlator'] as String? ?? '',
      uploadDate: (json['upload_date'] as num?)?.toInt() ?? 0,
      tags: ((json['tags'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TagModel.fromJson)
          .toList(),
      numPages: (json['num_pages'] as num?)?.toInt() ?? 0,
      numFavorites: (json['num_favorites'] as num?)?.toInt() ?? 0,
      pages: ((json['pages'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PageInfo.fromJson)
          .toList(),
      comments: json['comments'] is List
          ? (json['comments'] as List)
              .whereType<Map<String, dynamic>>()
              .map(CommentModel.fromJson)
              .toList()
          : null,
      commentCount: (json['comment_count'] as num?)?.toInt(),
      related: json['related'] is List
          ? (json['related'] as List)
              .whereType<Map<String, dynamic>>()
              .map(GalleryListItem.fromJson)
              .toList()
          : null,
      isFavorited: json['is_favorited'] as bool?,
      suggestions: json['suggestions'] is Map<String, dynamic>
          ? GallerySuggestionsBundle.fromJson(
              json['suggestions'] as Map<String, dynamic>)
          : null,
    );
  }

  GalleryDetail copyWith({
    bool? isFavorited,
    int? numFavorites,
    List<CommentModel>? comments,
    int? commentCount,
    GallerySuggestionsBundle? suggestions,
  }) {
    return GalleryDetail(
      id: id,
      mediaId: mediaId,
      title: title,
      cover: cover,
      thumbnail: thumbnail,
      scanlator: scanlator,
      uploadDate: uploadDate,
      tags: tags,
      numPages: numPages,
      numFavorites: numFavorites ?? this.numFavorites,
      pages: pages,
      comments: comments ?? this.comments,
      commentCount: commentCount ?? this.commentCount,
      related: related,
      isFavorited: isFavorited ?? this.isFavorited,
      suggestions: suggestions ?? this.suggestions,
    );
  }
}

class FavoriteResponse {
  final bool favorited;
  final int? numFavorites;

  const FavoriteResponse({required this.favorited, this.numFavorites});

  factory FavoriteResponse.fromJson(Map<String, dynamic> json) {
    return FavoriteResponse(
      favorited: json['favorited'] as bool? ?? false,
      numFavorites: (json['num_favorites'] as num?)?.toInt(),
    );
  }
}

class DownloadResponse {
  final String url;
  final int expiresAt;

  const DownloadResponse({required this.url, required this.expiresAt});

  factory DownloadResponse.fromJson(Map<String, dynamic> json) {
    return DownloadResponse(
      url: json['url'] as String? ?? '',
      expiresAt: (json['expires_at'] as num?)?.toInt() ?? 0,
    );
  }
}

class CreatedTag {
  final String type;
  final String name;

  const CreatedTag({required this.type, required this.name});

  Map<String, dynamic> toJson() => {'type': type, 'name': name};
}

class SubmitEditRequest {
  final List<CreatedTag> createdTags;
  final List<int> addedTags;
  final List<int> removedTags;

  const SubmitEditRequest({
    this.createdTags = const [],
    this.addedTags = const [],
    this.removedTags = const [],
  });

  Map<String, dynamic> toJson() => {
        'created_tags': createdTags.map((e) => e.toJson()).toList(),
        'added_tags': addedTags,
        'removed_tags': removedTags,
      };
}

class SubmitEditResponse {
  final bool success;
  final int editId;
  final bool autoApplied;

  const SubmitEditResponse({
    required this.success,
    required this.editId,
    required this.autoApplied,
  });

  factory SubmitEditResponse.fromJson(Map<String, dynamic> json) {
    return SubmitEditResponse(
      success: json['success'] as bool? ?? false,
      editId: (json['edit_id'] as num?)?.toInt() ?? 0,
      autoApplied: json['auto_applied'] as bool? ?? false,
    );
  }
}
