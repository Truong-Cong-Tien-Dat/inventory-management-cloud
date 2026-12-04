import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/auth_user.dart';

class AuthSessionSnapshot {
  const AuthSessionSnapshot({
    required this.authenticated,
    this.user,
    this.imageUploadEnabled = false,
  });

  final bool authenticated;
  final AuthUser? user;
  final bool imageUploadEnabled;
}

class AuthService {
  AuthService(this._client);

  final ApiClient _client;

  Future<AuthSessionSnapshot> me() async {
    final envelope = await _client.get('/api/auth/me');
    final data = envelope.data;
    if (data is! Map) {
      _client.csrfToken = null;
      return const AuthSessionSnapshot(authenticated: false);
    }

    final authenticated = data['authenticated'] == true;
    final rawUser = data['user'];
    final csrf = data['csrfToken'];
    final rawImage = data['imageUpload'];
    final imageEnabled = rawImage is Map && rawImage['enabled'] == true;

    if (!authenticated || rawUser is! Map) {
      _client.csrfToken = null;
      return const AuthSessionSnapshot(authenticated: false);
    }

    _client.csrfToken = csrf is String && csrf.isNotEmpty ? csrf : null;
    return AuthSessionSnapshot(
      authenticated: true,
      user: AuthUser.fromJson(Map<String, dynamic>.from(rawUser)),
      imageUploadEnabled: imageEnabled,
    );
  }

  Future<AuthUser> login({
    required String username,
    required String password,
  }) async {
    final envelope = await _client.post(
      '/api/auth/login',
      body: {'username': username.trim(), 'password': password},
    );
    final data = envelope.data;
    if (data is! Map || data['user'] is! Map) {
      throw ApiException.invalidResponse();
    }

    final csrf = data['csrfToken'];
    _client.csrfToken = csrf is String && csrf.isNotEmpty ? csrf : null;
    return AuthUser.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  Future<void> logout() async {
    try {
      await _client.post('/api/auth/logout');
    } finally {
      _client.csrfToken = null;
    }
  }
}
