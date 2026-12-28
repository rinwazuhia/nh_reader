import 'package:flutter/material.dart';

class GalleryLanguageInfo {
  final String code;
  final String label;
  final Color color;
  final bool isTranslated;

  const GalleryLanguageInfo({
    required this.code,
    required this.label,
    required this.color,
    this.isTranslated = false,
  });
}

const int kEnglishTagId = 12227;
const int kChineseTagId = 29963;
const int kJapaneseTagId = 6346;
const int kTranslatedTagId = 17249;

GalleryLanguageInfo? detectGalleryLanguage(List<int> tagIds) {
  if (tagIds.isEmpty) return null;
  final hasTranslated = tagIds.contains(kTranslatedTagId);

  if (tagIds.contains(kEnglishTagId)) {
    return GalleryLanguageInfo(
      code: 'EN',
      label: 'English',
      color: const Color(0xFF2563EB),
      isTranslated: hasTranslated,
    );
  }
  if (tagIds.contains(kChineseTagId)) {
    return GalleryLanguageInfo(
      code: 'CN',
      label: 'Chinese',
      color: const Color(0xFFD97706),
      isTranslated: hasTranslated,
    );
  }
  if (tagIds.contains(kJapaneseTagId)) {
    return GalleryLanguageInfo(
      code: 'JP',
      label: 'Japanese',
      color: const Color(0xFFBE123C),
      isTranslated: hasTranslated,
    );
  }
  if (hasTranslated) {
    return const GalleryLanguageInfo(
      code: 'TL',
      label: 'Translated',
      color: Color(0xFF059669),
      isTranslated: true,
    );
  }
  return null;
}
