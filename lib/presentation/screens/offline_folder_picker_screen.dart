import 'dart:io';
import 'package:flutter/material.dart';
import '../../data/services/offline_download_service.dart';

class OfflineFolderPickerScreen extends StatefulWidget {
  final String rootPath;
  final String initialPath;
  final Future<String?> Function()? onOpenSystemPicker;

  const OfflineFolderPickerScreen({
    super.key,
    required this.rootPath,
    required this.initialPath,
    this.onOpenSystemPicker,
  });

  @override
  State<OfflineFolderPickerScreen> createState() =>
      _OfflineFolderPickerScreenState();
}

class _OfflineFolderPickerScreenState extends State<OfflineFolderPickerScreen> {
  late Directory _currentDir;
  List<Directory> _subdirs = const [];
  bool _loading = true;
  String? _error;

  static String _normalize(String path) {
    var s = path.replaceAll('\\', '/');
    while (s.length > 1 && s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  static String _baseName(String path) {
    final n = _normalize(path);
    final idx = n.lastIndexOf('/');
    return idx == -1 ? n : n.substring(idx + 1);
  }

  bool get _canGoUp =>
      _normalize(_currentDir.path) != _normalize(widget.rootPath);

  @override
  void initState() {
    super.initState();
    final normRoot = _normalize(widget.rootPath);
    final normInit = _normalize(widget.initialPath);
    final isWithinRoot =
        normInit == normRoot || normInit.startsWith('$normRoot/');
    final candidate =
        isWithinRoot ? Directory(widget.initialPath) : Directory(widget.rootPath);
    _currentDir =
        candidate.existsSync() ? candidate : Directory(widget.rootPath);
    _loadSubdirs();
  }

  void _loadSubdirs() {
    try {
      if (!_currentDir.existsSync()) {
        _currentDir.createSync(recursive: true);
      }
      final dirs = <Directory>[];
      for (final entity in _currentDir.listSync(followLinks: false)) {
        if (entity is Directory) {
          final name = _baseName(entity.path);
          if (!name.startsWith('.')) {
            dirs.add(entity);
          }
        }
      }
      dirs.sort(
        (a, b) => _baseName(a.path)
            .toLowerCase()
            .compareTo(_baseName(b.path).toLowerCase()),
      );
      setState(() {
        _subdirs = dirs;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _subdirs = const [];
        _loading = false;
        _error = e.toString();
      });
    }
  }

  void _enterDir(Directory dir) {
    _currentDir = dir;
    _loadSubdirs();
  }

  void _goUp() {
    if (!_canGoUp) return;
    final parent = _currentDir.parent;
    final normRoot = _normalize(widget.rootPath);
    final normParent = _normalize(parent.path);
    if (normParent == normRoot || normParent.startsWith('$normRoot/')) {
      _enterDir(parent);
    } else {
      _enterDir(Directory(widget.rootPath));
    }
  }

  Future<void> _createNewFolder() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _NewFolderDialog(),
    );
    if (name == null || name.isEmpty || !mounted) return;

    final sanitized = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '').trim();
    if (sanitized.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid folder name')),
      );
      return;
    }

    try {
      final newDir = Directory(
        '${_currentDir.path}${Platform.pathSeparator}$sanitized',
      );
      if (!newDir.existsSync()) {
        newDir.createSync(recursive: true);
      }
      _enterDir(newDir);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create folder: $e')),
        );
      }
    }
  }

  Future<void> _openSystemPicker() async {
    final cb = widget.onOpenSystemPicker;
    if (cb == null) return;
    try {
      final picked = await cb();
      if (!mounted) return;
      if (picked != null && picked.trim().isNotEmpty) {
        Navigator.of(context).pop(picked.trim());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('System picker failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final displayPath = OfflineDownloadService.formatDisplayPath(_currentDir.path);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Offline Folder'),
        actions: [
          IconButton(
            key: const Key('folder_picker_new_folder'),
            icon: const Icon(Icons.create_new_folder_outlined),
            tooltip: 'New folder',
            onPressed: _createNewFolder,
          ),
          if (widget.onOpenSystemPicker != null)
            IconButton(
              key: const Key('folder_picker_system'),
              icon: const Icon(Icons.open_in_new),
              tooltip: 'System file picker',
              onPressed: _openSystemPicker,
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
              border: Border(
                bottom: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
            ),
            child: Row(
              children: [
                if (_canGoUp)
                  IconButton(
                    key: const Key('folder_picker_up'),
                    icon: const Icon(Icons.arrow_upward, size: 20),
                    tooltip: 'Parent folder',
                    onPressed: _goUp,
                    visualDensity: VisualDensity.compact,
                  )
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.sd_storage_outlined, size: 18),
                  ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    displayPath,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Could not read folder:\n$_error',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: _loadSubdirs,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _subdirs.isEmpty
                        ? Center(
                            child: Text(
                              'No subfolders here',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _subdirs.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final dir = _subdirs[i];
                              final name = _baseName(dir.path);
                              return ListTile(
                                leading: const Icon(Icons.folder_outlined),
                                title: Text(name),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => _enterDir(dir),
                              );
                            },
                          ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('folder_picker_select'),
                  icon: const Icon(Icons.check),
                  label: const Text(
                    'Use this folder',
                    textAlign: TextAlign.center,
                  ),
                  onPressed: () =>
                      Navigator.of(context).pop(_currentDir.path),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewFolderDialog extends StatefulWidget {
  const _NewFolderDialog();

  @override
  State<_NewFolderDialog> createState() => _NewFolderDialogState();
}

class _NewFolderDialogState extends State<_NewFolderDialog> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Folder'),
      content: TextField(
        key: const Key('folder_picker_new_name_field'),
        controller: _ctrl,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'e.g. NH Reader',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('folder_picker_new_create_btn'),
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
          child: const Text('Create'),
        ),
      ],
    );
  }
}
