import '../models/health_status.dart';
import '../services/health_service.dart';
import 'safe_change_notifier.dart';

class HealthProvider extends SafeChangeNotifier {
  HealthProvider(this._service);

  final HealthService _service;

  bool? _online;
  bool _checking = false;
  bool _imageUploadEnabled = false;
  bool _imageUploadAvailable = false;
  bool _authRequired = false;
  bool _authenticated = false;
  int _requestId = 0;

  bool? get online => _online;
  bool get checking => _checking;

  /// Safe-by-default capability flag: image mutations stay disabled unless the
  /// backend explicitly reports them enabled for the current session.
  bool get imageUploadEnabled => _online == true && _imageUploadEnabled;
  bool get imageUploadAvailable => _online == true && _imageUploadAvailable;
  bool get authRequired => _online == true && _authRequired;
  bool get authenticated => _online == true && _authenticated;

  void _applyStatus(HealthStatus result) {
    _online = result.online;
    _imageUploadEnabled = result.imageUploadEnabled;
    _imageUploadAvailable = result.imageUploadAvailable;
    _authRequired = result.authRequired;
    _authenticated = result.authenticated;
  }

  Future<void> check() async {
    final requestId = ++_requestId;
    _checking = true;
    safeNotifyListeners();

    try {
      final result = await _service.check();
      if (requestId != _requestId || isDisposed) return;
      _applyStatus(result);
    } catch (_) {
      if (requestId != _requestId || isDisposed) return;
      _online = false;
      _imageUploadEnabled = false;
      _imageUploadAvailable = false;
      _authRequired = false;
      _authenticated = false;
    } finally {
      if (requestId == _requestId && !isDisposed) {
        _checking = false;
        safeNotifyListeners();
      }
    }
  }
}
