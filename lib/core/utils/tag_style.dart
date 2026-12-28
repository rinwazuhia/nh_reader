import 'package:flutter/material.dart';
import '../../data/models/tag.dart';

Color tagTypeColor(BuildContext context, String tagType) {
  switch (tagType) {
    case 'artist':
      return Colors.orangeAccent;
    case 'parody':
      return Colors.purpleAccent;
    case 'character':
      return Colors.tealAccent;
    case 'group':
      return Colors.lightBlueAccent;
    case 'language':
      return Colors.greenAccent;
    case 'category':
      return Colors.amberAccent;
    default:
      return Theme.of(context).colorScheme.primary;
  }
}

IconData tagTypeIcon(String tagType) {
  switch (tagType) {
    case 'artist':
      return Icons.brush_outlined;
    case 'parody':
      return Icons.auto_stories_outlined;
    case 'character':
      return Icons.person_outline;
    case 'group':
      return Icons.groups_outlined;
    case 'language':
      return Icons.translate;
    case 'category':
      return Icons.category_outlined;
    default:
      return Icons.sell_outlined;
  }
}

class TagLinkVisual {
  final IconData icon;
  final Color color;
  final String label;

  const TagLinkVisual({
    required this.icon,
    required this.color,
    required this.label,
  });
}

TagLinkVisual tagLinkVisual(String service) {
  switch (service.trim().toLowerCase()) {
    case 'pixiv':
      return const TagLinkVisual(
        icon: Icons.palette_outlined,
        color: Color(0xFF0096FA),
        label: 'Pixiv',
      );
    case 'twitter':
    case 'x':
      return const TagLinkVisual(
        icon: Icons.alternate_email,
        color: Color(0xFF38BDF8),
        label: 'X / Twitter',
      );
    case 'fanbox':
      return const TagLinkVisual(
        icon: Icons.card_giftcard_outlined,
        color: Color(0xFFF59E0B),
        label: 'FANBOX',
      );
    case 'fantia':
      return const TagLinkVisual(
        icon: Icons.favorite_outline,
        color: Color(0xFFEC4899),
        label: 'Fantia',
      );
    case 'skeb':
      return const TagLinkVisual(
        icon: Icons.draw_outlined,
        color: Color(0xFF2DD4BF),
        label: 'Skeb',
      );
    case 'patreon':
      return const TagLinkVisual(
        icon: Icons.volunteer_activism_outlined,
        color: Color(0xFFF97316),
        label: 'Patreon',
      );
    case 'bluesky':
    case 'bsky':
      return const TagLinkVisual(
        icon: Icons.cloud_outlined,
        color: Color(0xFF60A5FA),
        label: 'Bluesky',
      );
    case 'mastodon':
      return const TagLinkVisual(
        icon: Icons.public,
        color: Color(0xFF818CF8),
        label: 'Mastodon',
      );
    case 'misskey':
      return const TagLinkVisual(
        icon: Icons.auto_awesome_outlined,
        color: Color(0xFF84CC16),
        label: 'Misskey',
      );
    case 'dlsite':
      return const TagLinkVisual(
        icon: Icons.shopping_bag_outlined,
        color: Color(0xFF3B82F6),
        label: 'DLsite',
      );
    case 'melonbooks':
      return const TagLinkVisual(
        icon: Icons.menu_book_outlined,
        color: Color(0xFF22C55E),
        label: 'Melonbooks',
      );
    case 'booth':
      return const TagLinkVisual(
        icon: Icons.storefront_outlined,
        color: Color(0xFFEF4444),
        label: 'BOOTH',
      );
    case 'github':
      return const TagLinkVisual(
        icon: Icons.code,
        color: Color(0xFF94A3B8),
        label: 'GitHub',
      );
    case 'youtube':
      return const TagLinkVisual(
        icon: Icons.play_circle_outline,
        color: Color(0xFFFF4444),
        label: 'YouTube',
      );
    case 'instagram':
      return const TagLinkVisual(
        icon: Icons.camera_alt_outlined,
        color: Color(0xFFE879F9),
        label: 'Instagram',
      );
    default:
      final trimmed = service.trim();
      return TagLinkVisual(
        icon: Icons.link,
        color: const Color(0xFF9CA3AF),
        label: trimmed.isNotEmpty
            ? trimmed[0].toUpperCase() + trimmed.substring(1)
            : 'Link',
      );
  }
}

String formatTagLinkLabel(TagLink link) {
  final rawLabel = link.label.trim();
  final rawHandle = link.handle.trim();
  final visual = tagLinkVisual(link.service);

  final base = rawLabel.isNotEmpty ? rawLabel : visual.label;
  if (rawHandle.isEmpty) return base;

  final normalizedBase = base.toLowerCase();
  final normalizedHandle = rawHandle.toLowerCase();
  if (normalizedBase == normalizedHandle ||
      normalizedBase.contains(normalizedHandle)) {
    return base;
  }
  return '$base ($rawHandle)';
}
