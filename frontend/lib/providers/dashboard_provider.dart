import '../core/network/api_exception.dart';
import '../models/dashboard_summary.dart';
import '../models/monthly_stats.dart';
import '../services/dashboard_service.dart';
import 'safe_change_notifier.dart';

class DashboardProvider extends SafeChangeNotifier {
  DashboardProvider(this._service);

  final DashboardService _service;

  DashboardSummary? _summary;
  MonthlyStats? _monthlyStats;
  bool _loading = false;
  bool _loadingMonthly = false;
  String? _error;
  String? _monthlyError;
  bool _lastIncludeMonthly = false;
  int _lastMonths = 6;
  int _requestId = 0;

  DashboardSummary? get summary => _summary;
  MonthlyStats? get monthlyStats => _monthlyStats;
  bool get loading => _loading;
  bool get loadingMonthly => _loadingMonthly;
  String? get error => _error;
  String? get monthlyError => _monthlyError;
  int get selectedMonths => _lastMonths;
  bool get hasData => _summary != null;

  void clear() {
    _requestId++;
    _summary = null;
    _monthlyStats = null;
    _error = null;
    _monthlyError = null;
    _loading = false;
    _loadingMonthly = false;
    _lastIncludeMonthly = false;
    safeNotifyListeners();
  }

  Future<void> load({bool? includeMonthlyStats, int? months}) async {
    final requestId = ++_requestId;
    final fetchMonthly = includeMonthlyStats ?? _lastIncludeMonthly;
    final requestedMonths = months ?? _lastMonths;
    _lastIncludeMonthly = fetchMonthly;
    _lastMonths = requestedMonths;

    _loading = true;
    _loadingMonthly = fetchMonthly;
    _error = null;
    _monthlyError = null;
    if (!fetchMonthly) {
      _monthlyStats = null;
    }
    safeNotifyListeners();

    try {
      final summaryFuture = _service.getSummary();
      final monthlyFuture = fetchMonthly
          ? _service.getMonthlyStats(months: requestedMonths).then<MonthlyStats?>(
              (value) => value,
              onError: (Object err) {
                if (requestId == _requestId && !isDisposed) {
                  _monthlyError = err is ApiException
                      ? err.userMessage
                      : 'Không thể tải biểu đồ thống kê theo tháng.';
                }
                return null;
              },
            )
          : Future<MonthlyStats?>.value(null);

      final result = await summaryFuture;
      final monthly = await monthlyFuture;
      if (requestId != _requestId || isDisposed) return;
      _summary = result;
      if (fetchMonthly && monthly != null) {
        _monthlyStats = monthly;
      }
    } on ApiException catch (error) {
      if (requestId != _requestId || isDisposed) return;
      _error = error.userMessage;
    } catch (_) {
      if (requestId != _requestId || isDisposed) return;
      _error = 'Không thể tải dữ liệu tổng quan. Vui lòng thử lại.';
    } finally {
      if (requestId == _requestId && !isDisposed) {
        _loading = false;
        _loadingMonthly = false;
        safeNotifyListeners();
      }
    }
  }

  Future<void> refresh({bool? includeMonthlyStats, int? months}) => load(
    includeMonthlyStats: includeMonthlyStats,
    months: months,
  );
}
