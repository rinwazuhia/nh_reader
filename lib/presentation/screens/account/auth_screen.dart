import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/api_constants.dart';
import '../../../data/models/cdn_config.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/core_providers.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  // API Key
  final _apiKeyCtrl = TextEditingController();

  // Direct User Token
  final _accessTokenCtrl = TextEditingController();
  final _refreshTokenCtrl = TextEditingController();

  // Login / Register / Reset
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _powChallengeCtrl = TextEditingController();
  final _powNonceCtrl = TextEditingController();
  final _captchaCtrl = TextEditingController();
  final _resetTokenCtrl = TextEditingController();

  PoWChallenge? _powInfo;
  CaptchaInfo? _captchaInfo;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _fetchSecurityMeta();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _apiKeyCtrl.dispose();
    _accessTokenCtrl.dispose();
    _refreshTokenCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _powChallengeCtrl.dispose();
    _powNonceCtrl.dispose();
    _captchaCtrl.dispose();
    _resetTokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchSecurityMeta() async {
    try {
      final api = ref.read(configApiProvider);
      final pow = await api.getPow();
      final cap = await api.getCaptcha();
      if (mounted) {
        setState(() {
          _powInfo = pow;
          _captchaInfo = cap;
          if (pow.difficulty == 0) {
            _powChallengeCtrl.text = '';
            _powNonceCtrl.text = '';
          } else {
            _powChallengeCtrl.text = pow.challenge;
          }
        });
      }
    } catch (_) {}
  }

  void _handleResult(bool ok, String successMsg) {
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(successMsg)));
      Navigator.of(context).pop();
    } else {
      final err = ref.read(authProvider).error ?? 'Authentication failed';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Authentication'),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabs: const [
            Tab(text: 'API Key'),
            Tab(text: 'User Token'),
            Tab(text: 'Login'),
            Tab(text: 'Register / Reset'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildApiKeyTab(auth),
          _buildUserTokenTab(auth),
          _buildLoginTab(auth),
          _buildRegisterResetTab(auth),
        ],
      ),
    );
  }

  Widget _buildApiKeyTab(AuthState auth) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Connect with API Key (Recommended)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Generate an API Key in your nhentai account settings and paste it below. Sent as Authorization: Key <your_key>.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => launchUrl(
            Uri.parse(ApiConstants.apiKeysSettingsUrl),
            mode: LaunchMode.externalApplication,
          ),
          icon: const Icon(Icons.open_in_new),
          label: const Text('Open nhentai API Key Settings'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _apiKeyCtrl,
          decoration: const InputDecoration(
            labelText: 'API Key',
            hintText: 'nh_...',
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: auth.isLoading
              ? null
              : () async {
                  final key = _apiKeyCtrl.text.trim();
                  if (key.isEmpty) return;
                  final ok = await ref
                      .read(authProvider.notifier)
                      .signInWithApiKey(key);
                  _handleResult(ok, 'API Key connected');
                },
          child: auth.isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Connect API Key'),
        ),
      ],
    );
  }

  Widget _buildUserTokenTab(AuthState auth) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Connect with User Access Token',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Paste a Bearer/User access token (and optional refresh token) to enable comment posting, edits, and profile management.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _accessTokenCtrl,
          decoration: const InputDecoration(labelText: 'Access Token'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _refreshTokenCtrl,
          decoration:
              const InputDecoration(labelText: 'Refresh Token (optional)'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: auth.isLoading
              ? null
              : () async {
                  final token = _accessTokenCtrl.text.trim();
                  if (token.isEmpty) return;
                  final ok = await ref
                      .read(authProvider.notifier)
                      .signInWithUserToken(
                        accessToken: token,
                        refreshToken: _refreshTokenCtrl.text.trim(),
                      );
                  _handleResult(ok, 'Signed in with User Token');
                },
          child: const Text('Save Token & Sign In'),
        ),
      ],
    );
  }

  Widget _buildLoginTab(AuthState auth) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _securityBanner(),
        const SizedBox(height: 12),
        TextField(
          controller: _usernameCtrl,
          decoration: const InputDecoration(labelText: 'Username or Email'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _passwordCtrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _captchaCtrl,
          decoration: const InputDecoration(
            labelText: 'CAPTCHA Response Token (if required)',
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _powChallengeCtrl,
                decoration: const InputDecoration(labelText: 'PoW Challenge'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _powNonceCtrl,
                decoration: const InputDecoration(labelText: 'PoW Nonce'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: auth.isLoading
              ? null
              : () async {
                  final ok = await ref
                      .read(authProvider.notifier)
                      .loginWithCredentials(
                        username: _usernameCtrl.text.trim(),
                        password: _passwordCtrl.text,
                        powChallenge: _powChallengeCtrl.text.trim(),
                        powNonce: _powNonceCtrl.text.trim(),
                        captchaResponse: _captchaCtrl.text.trim(),
                      );
                  _handleResult(ok, 'Logged in successfully');
                },
          child: auth.isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Login'),
        ),
      ],
    );
  }

  Widget _buildRegisterResetTab(AuthState auth) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _securityBanner(),
        const SizedBox(height: 12),
        const Text(
          'Create Account',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _usernameCtrl,
          decoration: const InputDecoration(labelText: 'Username (3-30 chars)'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _emailCtrl,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _passwordCtrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password (min 8 chars)'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _captchaCtrl,
          decoration: const InputDecoration(
            labelText: 'CAPTCHA Response Token',
          ),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: auth.isLoading
              ? null
              : () async {
                  final ok = await ref.read(authProvider.notifier).register(
                        username: _usernameCtrl.text.trim(),
                        email: _emailCtrl.text.trim(),
                        password: _passwordCtrl.text,
                        powChallenge: _powChallengeCtrl.text.trim(),
                        powNonce: _powNonceCtrl.text.trim(),
                        captchaResponse: _captchaCtrl.text.trim(),
                      );
                  _handleResult(ok, 'Account registered');
                },
          child: const Text('Register'),
        ),
        const Divider(height: 28),
        const Text(
          'Password Reset',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () async {
            try {
              await ref.read(authApiProvider).requestPasswordReset(
                    usernameOrEmail: _usernameCtrl.text.trim().isNotEmpty
                        ? _usernameCtrl.text.trim()
                        : _emailCtrl.text.trim(),
                    powChallenge: _powChallengeCtrl.text.trim(),
                    powNonce: _powNonceCtrl.text.trim(),
                    captchaResponse: _captchaCtrl.text.trim(),
                  );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Reset email requested')),
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text('$e')));
              }
            }
          },
          child: const Text('Request Reset Email'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _resetTokenCtrl,
          decoration: const InputDecoration(labelText: 'Email Reset Token'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () async {
            try {
              await ref.read(authApiProvider).confirmPasswordReset(
                    token: _resetTokenCtrl.text.trim(),
                    password: _passwordCtrl.text,
                    powChallenge: _powChallengeCtrl.text.trim(),
                    powNonce: _powNonceCtrl.text.trim(),
                    captchaResponse: _captchaCtrl.text.trim(),
                  );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Password reset confirmed')),
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text('$e')));
              }
            }
          },
          child: const Text('Confirm New Password'),
        ),
      ],
    );
  }

  Widget _securityBanner() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'PoW difficulty: ${_powInfo?.difficulty ?? "..."} • CAPTCHA: ${_captchaInfo?.provider ?? "..."}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
