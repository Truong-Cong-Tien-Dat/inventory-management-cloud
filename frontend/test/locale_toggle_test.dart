import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:inventory_frontend/core/network/api_client.dart';
import 'package:inventory_frontend/core/network/api_exception.dart';
import 'package:inventory_frontend/core/utils/formatters.dart';
import 'package:inventory_frontend/core/utils/image_validation.dart';
import 'package:inventory_frontend/core/utils/validators.dart';
import 'package:inventory_frontend/l10n/app_strings.dart';
import 'package:inventory_frontend/providers/auth_provider.dart';
import 'package:inventory_frontend/providers/category_provider.dart';
import 'package:inventory_frontend/providers/dashboard_provider.dart';
import 'package:inventory_frontend/providers/global_refresh_controller.dart';
import 'package:inventory_frontend/providers/health_provider.dart';
import 'package:inventory_frontend/providers/locale_provider.dart';
import 'package:inventory_frontend/screens/auth/login_screen.dart';
import 'package:inventory_frontend/screens/dashboard/dashboard_screen.dart';
import 'package:inventory_frontend/screens/shell/app_shell.dart';
import 'package:inventory_frontend/services/auth_service.dart';
import 'package:inventory_frontend/services/category_service.dart';
import 'package:inventory_frontend/services/dashboard_service.dart';
import 'package:inventory_frontend/services/health_service.dart';
import 'package:inventory_frontend/widgets/locale_toggle_button.dart';
import 'package:inventory_frontend/widgets/monthly_charts_section.dart';
import 'package:provider/provider.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _userJson(String role) => {
  'id': role == 'admin' ? 1 : 2,
  'username': role == 'admin' ? 'admin' : 'nhanvien',
  'fullName': role == 'admin' ? 'Quản trị viên' : 'Nhân viên kho',
  'role': role,
};

ApiClient _mockApi(String role) {
  return ApiClient(
    baseUrl: 'http://test.local',
    client: MockClient((request) async {
      switch (request.url.path) {
        case '/api/health':
          return _json({
            'data': {
              'status': 'ok',
              'imageUpload': {'enabled': role == 'admin'},
            },
          });
        case '/api/capabilities':
          return _json({
            'data': {
              'imageUpload': {'enabled': role == 'admin'},
              'authenticated': true,
              'user': _userJson(role),
            },
          });
        case '/api/auth/me':
          return _json({
            'data': {
              'authenticated': true,
              'user': _userJson(role),
              'csrfToken': 'csrf-$role',
              'imageUpload': {'enabled': role == 'admin'},
            },
          });
        case '/api/categories':
          return _json({'data': []});
        case '/api/dashboard/summary':
          return _json({
            'data': {
              'totalActiveProducts': 12,
              'totalUnitsInStock': 400,
              'lowStockProducts': 2,
              'outOfStockProducts': 1,
              'inventoryValue': 50000000,
              'recentTransactions': [],
            },
          });
        case '/api/dashboard/monthly-stats':
          return _json({
            'data': {
              'months': 6,
              'items': [
                {
                  'month': '2026-07',
                  'inOrders': 2,
                  'outOrders': 1,
                  'inUnits': 20,
                  'outUnits': 5,
                  'inValue': 2000000,
                  'outValue': 500000,
                },
                {
                  'month': '2026-08',
                  'inOrders': 3,
                  'outOrders': 4,
                  'inUnits': 30,
                  'outUnits': 18,
                  'inValue': 6000000,
                  'outValue': 4200000,
                },
              ],
            },
          });
        default:
          return _json({'data': null});
      }
    }),
  );
}

Widget _wrapWithLocale({
  required ApiClient api,
  required AuthProvider auth,
  required LocaleProvider localeProvider,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      Provider<CategoryService>(create: (_) => CategoryService(api)),
      Provider<DashboardService>(create: (_) => DashboardService(api)),
      Provider<HealthService>(create: (_) => HealthService(api)),
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider<LocaleProvider>.value(value: localeProvider),
      ChangeNotifierProvider(create: (_) => HealthProvider(HealthService(api))),
      ChangeNotifierProvider(
        create: (_) => CategoryProvider(CategoryService(api)),
      ),
      ChangeNotifierProvider(
        create: (_) => DashboardProvider(DashboardService(api)),
      ),
      ChangeNotifierProvider(create: (_) => GlobalRefreshController()),
    ],
    child: Consumer<LocaleProvider>(
      builder: (context, locale, _) {
        return MaterialApp(
          locale: locale.locale,
          home: child,
        );
      },
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN');
    await initializeDateFormatting('en_US');
  });

  tearDown(() {
    AppFormatters.setLocale('vi_VN');
  });

  group('LocaleProvider & formatting/validation unit tests', () {
    test('defaults to Vietnamese and toggles cleanly to English', () {
      final provider = LocaleProvider();
      expect(provider.locale.languageCode, 'vi');
      expect(provider.isEnglish, isFalse);

      provider.toggleLocale();
      expect(provider.locale.languageCode, 'en');
      expect(provider.isEnglish, isTrue);

      provider.setLocale(const Locale('vi'));
      expect(provider.locale.languageCode, 'vi');
      expect(provider.isEnglish, isFalse);
    });

    test('formats dates and months per locale while keeping VND currency', () {
      final dt = DateTime(2026, 7, 15, 14, 30);

      AppFormatters.setLocale('vi_VN');
      expect(AppFormatters.date(dt), '15/07/2026');
      expect(AppFormatters.dateTime(dt), '15/07/2026 14:30');
      expect(AppFormatters.monthYear('2026-07'), 'T7/26');
      final viCurrency = AppFormatters.currency(250000);
      expect(viCurrency, contains('₫'));

      AppFormatters.setLocale('en_US');
      expect(AppFormatters.date(dt), 'Jul 15, 2026');
      expect(AppFormatters.dateTime(dt), 'Jul 15, 2026 14:30');
      expect(AppFormatters.monthYear('2026-07'), 'Jul 26');
      expect(AppFormatters.currency(250000), viCurrency);
    });

    test('validators, image validation, and API errors localize VI/EN', () {
      expect(AppValidators.sku(''), contains('không được để trống'));
      expect(AppValidators.sku('', isEnglish: true), 'SKU is required.');

      expect(
        const ImageValidationFailure(imageTooLargeMessage, code: 'too_large')
            .localizedMessage(isEnglish: true),
        imageTooLargeMessageEn,
      );

      const authErr = ApiException(code: 'AUTH_REQUIRED', message: '');
      expect(authErr.userMessage, contains('hết hạn'));
      expect(
        authErr.localizedMessage(isEnglish: true),
        contains('session has expired'),
      );

      const forbiddenErr = ApiException(code: 'FORBIDDEN', message: '');
      expect(forbiddenErr.userMessage, contains('không có quyền'));
      expect(
        forbiddenErr.localizedMessage(isEnglish: true),
        contains('do not have permission'),
      );

      const stockErr = ApiException(code: 'INSUFFICIENT_STOCK', message: '');
      expect(stockErr.userMessage, contains('tồn kho không đủ'));
      expect(
        stockErr.localizedMessage(isEnglish: true),
        contains('Insufficient stock'),
      );

      expect(AppStrings.vi.categoryDisplayName('Thiết bị điện tử'), 'Thiết bị điện tử');
      expect(AppStrings.en.categoryDisplayName('Lưu trữ'), 'Storage');
      expect(AppStrings.en.categoryDisplayName('Nội thất'), 'Furniture');
      expect(AppStrings.en.categoryDisplayName('Phụ kiện'), 'Accessories');
      expect(AppStrings.en.categoryDisplayName('Thiết bị điện tử'), 'Electronics');
      expect(AppStrings.en.categoryDisplayName('Văn phòng phẩm'), 'Office Supplies');
      expect(AppStrings.en.categoryDisplayName('Custom Category'), 'Custom Category');
      expect(AppStrings.en.userDisplayName('Quản trị viên kho'), 'Warehouse Admin');
      expect(AppStrings.en.userDisplayName('Nhân viên kho xưởng'), 'Warehouse Staff');
    });
  });

  group('UI toggle widget tests', () {
    testWidgets('LoginScreen toggles between Vietnamese and English', (
      tester,
    ) async {
      final api = _mockApi('admin');
      final auth = AuthProvider(AuthService(api));
      await auth.checkSession();
      final localeProvider = LocaleProvider();

      await tester.pumpWidget(
        _wrapWithLocale(
          api: api,
          auth: auth,
          localeProvider: localeProvider,
          child: const LoginScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kho Thông Minh'), findsOneWidget);
      expect(find.text('Đăng nhập'), findsOneWidget);
      expect(find.byKey(LocaleToggleButton.toggleKey), findsOneWidget);

      await tester.tap(find.byKey(LocaleToggleButton.toggleKey));
      await tester.pumpAndSettle();

      expect(find.text('Smart Inventory'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('System role permissions'), findsOneWidget);
    });

    testWidgets(
      'AppShell, Dashboard, and Admin monthly charts update when toggled',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = _mockApi('admin');
        final auth = AuthProvider(AuthService(api));
        await auth.checkSession();
        final localeProvider = LocaleProvider();

        await tester.pumpWidget(
          _wrapWithLocale(
            api: api,
            auth: auth,
            localeProvider: localeProvider,
            child: const AppShell(
              location: '/',
              child: DashboardScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tổng quan'), findsWidgets);
        expect(find.text('Thống kê theo tháng (Admin)'), findsOneWidget);
        expect(find.text('Sản phẩm đang hoạt động'), findsOneWidget);
        expect(find.byKey(MonthlyChartsSection.sectionKey), findsOneWidget);
        expect(find.text('6 tháng'), findsOneWidget);

        await tester.tap(find.byKey(LocaleToggleButton.toggleKey));
        await tester.pumpAndSettle();

        expect(find.text('Dashboard'), findsWidgets);
        expect(find.text('Products'), findsWidgets);
        expect(find.text('Sign out'), findsOneWidget);
        expect(find.text('Active products'), findsOneWidget);
        expect(find.text('Monthly analytics (Admin)'), findsOneWidget);
        expect(
          find.text('Monthly stock-in vs stock-out orders'),
          findsOneWidget,
        );
        expect(find.text('Monthly stock-out sales value'), findsOneWidget);
        expect(find.text('6 mo'), findsOneWidget);
        expect(find.text('Jul 26'), findsWidgets);
      },
    );

    testWidgets(
      'Mobile 390x844 AppShell has zero overflow with VI/EN toggle for Admin and Staff',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final role in ['admin', 'staff']) {
          final api = _mockApi(role);
          final auth = AuthProvider(AuthService(api));
          await auth.checkSession();
          final localeProvider = LocaleProvider();

          await tester.pumpWidget(
            _wrapWithLocale(
              api: api,
              auth: auth,
              localeProvider: localeProvider,
              child: const AppShell(
                location: '/categories',
                child: SizedBox.expand(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$role vi overflow');

          expect(find.byKey(LocaleToggleButton.toggleKey), findsOneWidget);
          await tester.tap(find.byKey(LocaleToggleButton.toggleKey));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$role en overflow');
        }
      },
    );
  });
}
