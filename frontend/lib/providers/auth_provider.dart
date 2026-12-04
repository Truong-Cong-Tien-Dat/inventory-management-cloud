import '../models/auth_user.dart';
import '../services/auth_service.dart';
import 'safe_change_notifier.dart';

class AuthProvider extends SafeChangeNotifier {
  AuthProvider(this._service);

  final AuthService _service;

  bool _initializing = true;
  bool _busy = false;
  AuthUser? _user;

  bool get initializing => _initializing;
  bool get busy => _busy;
  AuthUser? get user => _user;
  bool get authenticated => _user != null;
  bool get isAdmin => _user?.isAdmin == true;
  bool get isStaff => _user?.isStaff == true;

  Future<void> checkSession() async {
    try {
      final snapshot = await _service.me();
      if (isDisposed) return;
      _user = snapshot.authenticated ? snapshot.user : null;
    } catch (_) {
      if (isDisposed) return;
      _user = null;
    } finally {
      if (!isDisposed) {
        _initializing = false;
        safeNotifyListeners();
      }
    }
  }

  Future<AuthUser> login({
    required String username,
    required String password,
  }) async {
    _busy = true;
    safeNotifyListeners();
    try {
      final user = await _service.login(
        username: username,
        password: password,
      );
      if (!isDisposed) {
        _user = user;
        _initializing = false;
      }
      return user;
    } finally {
      if (!isDisposed) {
        _busy = false;
        safeNotifyListeners();
      }
    }
  }

  Future<void> logout() async {
    _busy = true;
    safeNotifyListeners();
    try {
      await _service.logout();
    } finally {
      if (!isDisposed) {
        _user = null;
        _busy = false;
        safeNotifyListeners();
      }
    }
  }

  void handleUnauthorized() {
    if (_user == null && !_initializing) return;
    _user = null;
    _initializing = false;
    safeNotifyListeners();
  }
}
