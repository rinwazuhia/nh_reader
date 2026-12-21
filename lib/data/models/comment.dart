import 'user.dart';

class CommentModel {
  final int id;
  final int galleryId;
  final UserPublic poster;
  final int postDate;
  final String body;

  const CommentModel({
    required this.id,
    required this.galleryId,
    required this.poster,
    required this.postDate,
    required this.body,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      galleryId: (json['gallery_id'] as num?)?.toInt() ?? 0,
      poster: UserPublic.fromJson(
        (json['poster'] as Map<String, dynamic>?) ?? const {},
      ),
      postDate: (json['post_date'] as num?)?.toInt() ?? 0,
      body: json['body'] as String? ?? '',
    );
  }
}
