import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../providers/auth_providers.dart';
import '../../widgets/cdn_image.dart';
import '../community/community_screen.dart';
import '../settings_screen.dart';
import 'api_keys_screen.dart';
import 'auth_screen.dart';
import 'blacklist_screen.dart';
import 'profile_edit_screen.dart';
import 'public_user_screen.dart';
import 'sessions_screen.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(authProvider.notifier).refreshProfile(),
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: auth.isAuthenticated
                    ? Row(
                        children: [
                          ClipOval(
                            child: SizedBox(
                              width: 56,
                              height: 56,
                              child: CdnImage(directUrl: user?.avatarUrl ?? ''),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.username ?? 'Authenticated User',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  auth.mode == AuthMode.apiKey
                                      ? 'Auth: API Key'
                                      : 'Auth: User Token',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if ((user?.email ?? '').isNotEmpty)
                                  Text(
                                    user!.email!,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          if (user != null)
                            IconButton(
                              icon: const Icon(Icons.open_in_new),
                              tooltip: 'Public Profile',
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => PublicUserScreen(
                                    userId: user.id,
                                    slug: user.slug,
                                    username: user.username,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Browsing as Guest',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Connect your API Key or sign in with your account to sync favorites, blacklist, comments, and higher rate limits.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AuthScreen(),
                              ),
                            ),
                            icon: const Icon(Icons.login),
                            label: const Text('Sign In / Connect API Key'),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 14),
            if (auth.isAuthenticated) ...[
              ListTile(
                leading: const Icon(Icons.block),
                title: const Text('Blacklist Manager'),
                subtitle: const Text('Manage hidden/blurred tag IDs'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BlacklistScreen()),
                ),
              ),
              if (auth.isUserToken) ...[
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Edit Profile & Avatar'),
                  subtitle: const Text('Update bio, email, password, or avatar'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const ProfileEditScreen()),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.vpn_key_outlined),
                  title: const Text('API Keys'),
                  subtitle: const Text('Create or revoke personal API keys'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ApiKeysScreen()),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.devices_outlined),
                  title: const Text('Active Sessions'),
                  subtitle: const Text('Manage logged-in devices'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SessionsScreen()),
                  ),
                ),
              ],
              const Divider(),
            ],
            ListTile(
              leading: const Icon(Icons.forum_outlined),
              title: const Text('Community Hub (GTS & Taxonomy)'),
              subtitle: const Text('Tag suggestions backlog, new tags, taxonomy'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CommunityScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('App Settings'),
              subtitle: const Text('Theme, reader direction, CDN mirrors'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
            ),
            if (auth.isAuthenticated) ...[
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text(
                  'Sign Out',
                  style: TextStyle(color: Colors.redAccent),
                ),
                onTap: () => ref.read(authProvider.notifier).logout(),
              ),
              if (auth.isUserToken)
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.redAccent),
                  title: const Text(
                    'Sign Out All Devices',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  onTap: () => ref.read(authProvider.notifier).logoutAll(),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
