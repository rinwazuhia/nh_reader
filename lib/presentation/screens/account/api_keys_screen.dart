import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/user.dart';
import '../../../providers/core_providers.dart';
import '../../widgets/empty_error_view.dart';

class ApiKeysScreen extends ConsumerStatefulWidget {
  const ApiKeysScreen({super.key});

  @override
  ConsumerState<ApiKeysScreen> createState() => _ApiKeysScreenState();
}

class _ApiKeysScreenState extends ConsumerState<ApiKeysScreen> {
  late Future<List<ApiKeyListItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(userApiProvider).listApiKeys();
  }

  void _reload() {
    setState(() {
      _future = ref.read(userApiProvider).listApiKeys();
    });
  }

  Future<void> _createKey() async {
    final nameCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();
    final captchaCtrl = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create API Key'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Key Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: purposeCtrl,
              decoration: const InputDecoration(labelText: 'Purpose (optional)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: captchaCtrl,
              decoration: const InputDecoration(
                labelText: 'CAPTCHA Response (if required)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (created != true || nameCtrl.text.trim().isEmpty) return;
    try {
      final resp = await ref.read(userApiProvider).createApiKey(
            name: nameCtrl.text.trim(),
            purpose: purposeCtrl.text.trim(),
            captchaResponse: captchaCtrl.text.trim(),
          );
      _reload();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Created: ${resp.name}'),
          content: SelectableText(resp.key),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: resp.key));
                Navigator.pop(ctx);
              },
              child: const Text('Copy & Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Create key failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('API Keys')),
      floatingActionButton: FloatingActionButton(
        onPressed: _createKey,
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<ApiKeyListItem>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return EmptyErrorView(
              icon: Icons.error_outline,
              title: 'Failed to load API keys',
              subtitle: snap.error.toString(),
              onRetry: _reload,
            );
          }
          final keys = snap.data ?? const [];
          if (keys.isEmpty) {
            return const EmptyErrorView(
              icon: Icons.vpn_key_off_outlined,
              title: 'No API keys yet',
            );
          }
          return ListView.separated(
            itemCount: keys.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final k = keys[i];
              return ListTile(
                title: Text(k.name),
                subtitle: Text(
                  '${k.keyPrefix}... • Created ${Formatters.formatUnixDate(k.createdAt)}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () async {
                    await ref.read(userApiProvider).revokeApiKey(k.id);
                    _reload();
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
