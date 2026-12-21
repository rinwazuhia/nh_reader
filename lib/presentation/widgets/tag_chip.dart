import 'package:flutter/material.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/tag.dart';

class TagChip extends StatelessWidget {
  final TagModel tag;
  final VoidCallback? onTap;
  final bool showType;

  const TagChip({
    super.key,
    required this.tag,
    this.onTap,
    this.showType = false,
  });

  Color _typeColor(BuildContext context) {
    switch (tag.type) {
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

  @override
  Widget build(BuildContext context) {
    final color = _typeColor(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showType) ...[
              Text(
                '${tag.type}:',
                style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
            ],
            Text(
              tag.name,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                Formatters.compactNumber(tag.count),
                style: TextStyle(
                  fontSize: 10,
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
