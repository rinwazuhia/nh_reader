import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PaginationBar extends StatelessWidget {
  final int page;
  final int numPages;
  final bool isLoading;
  final ValueChanged<int> onPageSelected;

  const PaginationBar({
    super.key,
    required this.page,
    required this.numPages,
    this.isLoading = false,
    required this.onPageSelected,
  });

  void _selectPage(int target) {
    HapticFeedback.selectionClick();
    onPageSelected(target);
  }

  @override
  Widget build(BuildContext context) {
    final safeTotal = numPages < 1 ? 1 : numPages;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isLoading)
          const LinearProgressIndicator(minHeight: 2.5)
        else
          Divider(
            height: 1,
            thickness: 1,
            color: scheme.outline.withValues(alpha: 0.3),
          ),
        Container(
          color: scheme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed:
                    !isLoading && page > 1 ? () => _selectPage(page - 1) : null,
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Previous Page',
              ),
              InkWell(
                onTap:
                    isLoading ? null : () => _showJumpDialog(context, safeTotal),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: isLoading
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Loading p.$page...',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        )
                      : Text(
                          'Page $page / $safeTotal',
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                ),
              ),
              IconButton(
                onPressed: !isLoading && page < safeTotal
                    ? () => _selectPage(page + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Next Page',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showJumpDialog(BuildContext context, int maxPage) async {
    final ctrl = TextEditingController(text: page.toString());
    final target = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Jump to page'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Page (1 - $maxPage)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim());
              if (v != null) {
                Navigator.pop(ctx, v.clamp(1, maxPage));
              }
            },
            child: const Text('Go'),
          ),
        ],
      ),
    );
    if (target != null && target != page) {
      _selectPage(target);
    }
  }
}
