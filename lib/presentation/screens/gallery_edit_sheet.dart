import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/gallery.dart';
import '../../data/models/tag.dart';
import '../../providers/core_providers.dart';

class GalleryEditSheet extends ConsumerStatefulWidget {
  final GalleryDetail gallery;

  const GalleryEditSheet({super.key, required this.gallery});

  @override
  ConsumerState<GalleryEditSheet> createState() => _GalleryEditSheetState();
}

class _GalleryEditSheetState extends ConsumerState<GalleryEditSheet> {
  final _searchCtrl = TextEditingController();
  final Set<int> _removedTagIds = {};
  final List<TagModel> _addedTags = [];
  List<TagModel> _searchResults = const [];
  bool _submitting = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchTags(String query) async {
    if (query.trim().length < 2) {
      setState(() => _searchResults = const []);
      return;
    }
    try {
      final res = await ref
          .read(tagApiProvider)
          .searchTags(query: query.trim(), limit: 12);
      if (mounted) setState(() => _searchResults = res);
    } catch (_) {}
  }

  Future<void> _submit() async {
    if (_removedTagIds.isEmpty && _addedTags.isEmpty) {
      Navigator.pop(context, false);
      return;
    }
    setState(() => _submitting = true);
    try {
      final resp = await ref.read(galleryApiProvider).submitEdit(
            widget.gallery.id,
            SubmitEditRequest(
              addedTags: _addedTags.map((e) => e.id).toList(),
              removedTags: _removedTagIds.toList(),
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            resp.autoApplied
                ? 'Edit #${resp.editId} applied immediately'
                : 'Edit #${resp.editId} submitted for review',
          ),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Edit failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Suggest Tag Edit (#${widget.gallery.id})',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _searchCtrl,
              onChanged: _searchTags,
              decoration: const InputDecoration(
                hintText: 'Search tags to add...',
                prefixIcon: Icon(Icons.add),
              ),
            ),
            if (_searchResults.isNotEmpty)
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _searchResults.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final t = _searchResults[i];
                    return ActionChip(
                      label: Text('${t.type}:${t.name}'),
                      onPressed: () {
                        if (!_addedTags.any((e) => e.id == t.id) &&
                            !widget.gallery.tags.any((e) => e.id == t.id)) {
                          setState(() => _addedTags.add(t));
                        }
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 10),
            if (_addedTags.isNotEmpty) ...[
              const Text('To Add:', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                children: _addedTags
                    .map(
                      (t) => InputChip(
                        label: Text('+ ${t.type}:${t.name}'),
                        onDeleted: () => setState(() => _addedTags.remove(t)),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
            ],
            const Text(
              'Existing Tags (tap to mark for removal):',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: widget.gallery.tags.map((t) {
                    final removed = _removedTagIds.contains(t.id);
                    return FilterChip(
                      label: Text('${t.type}:${t.name}'),
                      selected: removed,
                      selectedColor: Colors.redAccent.withValues(alpha: 0.25),
                      onSelected: (sel) {
                        setState(() {
                          if (sel) {
                            _removedTagIds.add(t.id);
                          } else {
                            _removedTagIds.remove(t.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Submit Edit'),
            ),
          ],
        ),
      ),
    );
  }
}
