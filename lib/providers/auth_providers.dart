import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage/auth_storage.dart';
import '../data/api/auth_api.dart';
import '../data/api/user_api.dart';
import '../data/models/user.dart';
import 'core_providers.dart';

class AuthState {
  final AuthMode mode;
  final UserMe? user;
  final bool isLoading;
  final bool initialized;
  final String? error;

  const AuthState({
    this.mode = AuthMode.none,
    this.user,
    this.isLoading = false,
    this.initialized = false,
    this.error,
  });

  bool get isAuthenticated => mode != AuthMode.none;
  bool get isUserToken => mode == AuthMode.userToken;

  AuthState copyWith({
    AuthMode? mode,
    UserMe? user,
    bool clearUser = false,
    bool? isLoading,
    bool? initialized,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      mode: mode ?? this.mode,
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      initialized: initialized ?? this.initialized,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthStorage _storage;
  final AuthApi _authApi;
  final UserApi _userApi;

  AuthNotifier(this._storage, this._authApi, this._userApi)
      : super(const AuthState()) {
    _restore();
  }

  Future<void> _restore() async {
    final mode = await _storage.getAuthMode();
    if (mode == AuthMode.none) {
      state = const AuthState(mode: AuthMode.none, initialized: true);
      return;
    }
    state = state.copyWith(mode: mode, isLoading: true, clearError: true);
    try {
      final me = await _userApi.getMe();
      state = AuthState(mode: mode, user: me, initialized: true);
    } catch (_) {
      state = AuthState(mode: mode, initialized: true);
    }
  }

  Future<void> refreshProfile() async {
    final mode = await _storage.getAuthMode();
    if (mode == AuthMode.none) {
      state = const AuthState(mode: AuthMode.none, initialized: true);
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final me = await _userApi.getMe();
      state = AuthState(mode: mode, user: me, initialized: true);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        initialized: true,
        error: e.toString(),
      );
    }
  }

  Future<bool> signInWithApiKey(String apiKey) async {
    state = state.copyWith(isLoading: true, clearError: true);
    await _storage.saveApiKey(apiKey);
    try {
      final me = await _userApi.getMe();
      state = AuthState(
        mode: AuthMode.apiKey,
        user: me,
        initialized: true,
      );
      return true;
    } catch (e) {
      await _storage.clearAuth();
      state = AuthState(
        mode: AuthMode.none,
        initialized: true,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<bool> signInWithUserToken({
    required String accessToken,
    String? refreshToken,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    await _storage.saveUserTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    try {
      final me = await _userApi.getMe();
      state = AuthState(
        mode: AuthMode.userToken,
        user: me,
        initialized: true,
      );
      return true;
    } catch (e) {
      await _storage.clearAuth();
      state = AuthState(
        mode: AuthMode.none,
        initialized: true,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<bool> loginWithCredentials({
    required String username,
    required String password,
    String powChallenge = '',
    String powNonce = '',
    String captchaResponse = '',
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final tokens = await _authApi.login(
        username: username,
        password: password,
        powChallenge: powChallenge,
        powNonce: powNonce,
        captchaResponse: captchaResponse,
      );
      await _storage.saveUserTokens(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
      UserMe? me;
      try {
        me = await _userApi.getMe();
      } catch (_) {
        me = UserMe(
          id: tokens.user.id,
          username: tokens.user.username,
          slug: tokens.user.slug,
          avatarUrl: tokens.user.avatarUrl,
          theme: tokens.user.theme,
          isStaff: tokens.user.isStaff,
          isSuperuser: tokens.user.isSuperuser,
          roles: tokens.user.roles,
          permissions: tokens.user.permissions,
        );
      }
      state = AuthState(
        mode: AuthMode.userToken,
        user: me,
        initialized: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        initialized: true,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<bool> register({
    required String username,
    required String email,
    required String password,
    String powChallenge = '',
    String powNonce = '',
    String captchaResponse = '',
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final tokens = await _authApi.register(
        username: username,
        email: email,
        password: password,
        powChallenge: powChallenge,
        powNonce: powNonce,
        captchaResponse: captchaResponse,
      );
      await _storage.saveUserTokens(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
      final me = await _userApi.getMe();
      state = AuthState(
        mode: AuthMode.userToken,
        user: me,
        initialized: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        initialized: true,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true);
    try {
      if (state.mode == AuthMode.userToken) {
        final rt = await _storage.getRefreshToken();
        if (rt != null && rt.isNotEmpty) {
          await _authApi.logout(rt);
        }
      }
    } catch (_) {}
    await _storage.clearAuth();
    state = const AuthState(mode: AuthMode.none, initialized: true);
  }

  Future<void> logoutAll() async {
    state = state.copyWith(isLoading: true);
    try {
      if (state.mode == AuthMode.userToken) {
        await _authApi.logoutAll();
      }
    } catch (_) {}
    await _storage.clearAuth();
    state = const AuthState(mode: AuthMode.none, initialized: true);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    ref.watch(authStorageProvider),
    ref.watch(authApiProvider),
    ref.watch(userApiProvider),
  );
});
