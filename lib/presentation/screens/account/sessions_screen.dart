import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/auth.dart';
import '../../../providers/core_providers.dart';
import '../../widgets/empty_error_view.dart';

class SessionsScreen extends ConsumerStatefulWidget {
  const SessionsScreen({super.key});

  @override
  ConsumerState<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends ConsumerState<SessionsScreen> {
  late Future<List<SessionListItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<SessionListItem>> _load() async {
    final rt = await ref.read(authStorageProvider).getRefreshToken();
    return ref.read(authApiProvider).getSessions(refreshToken: rt);
  }

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Active Sessions')),
      body: FutureBuilder<List<SessionListItem>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return EmptyErrorView(
              icon: Icons.error_outline,
              title: 'Failed to load sessions',
              subtitle: snap.error.toString(),
              onRetry: _reload,
            );
          }
          final sessions = snap.data ?? const [];
          if (sessions.isEmpty) {
            return const EmptyErrorView(
              icon: Icons.devices,
              title: 'No active sessions',
            );
          }
          return ListView.separated(
            itemCount: sessions.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final s = sessions[i];
              return ListTile(
                leading: Icon(
                  s.current ? Icons.smartphone : Icons.devices_other,
                  color: s.current
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                title: Text(
                  s.userAgent ?? 'Unknown Client',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${s.ipAddress ?? '-'} • Expires ${Formatters.formatUnixDate(s.expiresAt)}',
                ),
                trailing: s.current
                    ? const Chip(label: Text('Current'))
                    : IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          await ref.read(authApiProvider).revokeSession(s.id);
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
