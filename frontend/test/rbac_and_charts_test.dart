import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:inventory_frontend/core/network/api_client.dart';
import 'package:inventory_frontend/core/network/api_exception.dart';
import 'package:inventory_frontend/providers/auth_provider.dart';
import 'package:inventory_frontend/providers/category_provider.dart';
import 'package:inventory_frontend/providers/dashboard_provider.dart';
import 'package:inventory_frontend/providers/global_refresh_controller.dart';
import 'package:inventory_frontend/providers/health_provider.dart';
import 'package:inventory_frontend/providers/product_list_provider.dart';
import 'package:inventory_frontend/screens/auth/login_screen.dart';
import 'package:inventory_frontend/screens/categories/categories_screen.dart';
import 'package:inventory_frontend/screens/dashboard/dashboard_screen.dart';
import 'package:inventory_frontend/screens/products/product_list_screen.dart';
import 'package:inventory_frontend/screens/shell/app_shell.dart';
import 'package:inventory_frontend/services/auth_service.dart';
import 'package:inventory_frontend/services/category_service.dart';
import 'package:inventory_frontend/services/dashboard_service.dart';
import 'package:inventory_frontend/services/health_service.dart';
import 'package:inventory_frontend/services/product_service.dart';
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

ApiClient _buildMockClient({
  List<http.BaseRequest>? recorded,
  String? initialRole,
}) {
  String? currentRole = initialRole;
  var csrf = currentRole == null ? null : 'csrf-$currentRole';

  late final ApiClient client;
  client = ApiClient(
    baseUrl: 'http://test.local',
    client: MockClient((request) async {
      recorded?.add(request);
      switch (request.url.path) {
        case '/api/health':
          return _json({
            'data': {
              'status': 'ok',
              'imageUpload': {'enabled': currentRole == 'admin'},
            },
          });
        case '/api/capabilities':
          return _json({
            'data': {
              'imageUpload': {'enabled': currentRole == 'admin'},
              'authenticated': currentRole != null,
              'user': currentRole == null ? null : _userJson(currentRole!),
            },
          });
        case '/api/auth/me':
          if (currentRole == null) {
            return _json({'data': {'authenticated': false, 'user': null}});
          }
          return _json({
            'data': {
              'authenticated': true,
              'user': _userJson(currentRole!),
              'csrfToken': csrf,
              'imageUpload': {'enabled': currentRole == 'admin'},
            },
          });
        case '/api/auth/login':
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final username = body['username'];
          final password = body['password'];
          if ((username == 'admin' && password == 'admin1234') ||
              (username == 'nhanvien' && password == 'staff1234')) {
            currentRole = username == 'admin' ? 'admin' : 'staff';
            csrf = 'csrf-$currentRole';
            return _json({
              'data': {
                'authenticated': true,
                'user': _userJson(currentRole!),
                'csrfToken': csrf,
              },
            });
          }
          return _json({
            'error': {
              'code': 'AUTH_INVALID_CREDENTIALS',
              'message': 'Invalid username or password',
            },
          }, 401);
        case '/api/auth/logout':
          currentRole = null;
          csrf = null;
          return _json({'data': {'authenticated': false, 'user': null}});
        case '/api/categories':
          return _json({
            'data': [
              {
                'id': 1,
                'name': 'Thiết bị điện tử',
                'productCount': 1,
                'createdAt': '2026-12-01T08:00:00.000Z',
              },
            ],
          });
        case '/api/products':
          return _json({
            'data': [
              {
                'id': 1,
                'sku': 'ELEC-001',
                'name': 'Bàn phím cơ',
                'categoryId': 1,
                'categoryName': 'Thiết bị điện tử',
                'description': null,
                'unitPrice': 1890000,
                'quantity': 12,
                'reorderLevel': 5,
                'stockStatus': 'IN_STOCK',
                'isActive': true,
                'imageUrl': null,
                'createdAt': '2026-12-01T08:00:00.000Z',
                'updatedAt': '2026-12-01T08:00:00.000Z',
              },
            ],
            'meta': {
              'page': 1,
              'limit': 20,
              'total': 1,
              'totalPages': 1,
              'hasNext': false,
              'hasPrev': false,
              'sort': 'createdAt',
              'order': 'desc',
            },
          });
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
          if (currentRole != 'admin') {
            return _json({
              'error': {'code': 'FORBIDDEN', 'message': 'Forbidden'},
            }, 403);
          }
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
  return client;
}

Widget _wrapApp(ApiClient api, AuthProvider auth, Widget child) {
  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      Provider<ProductService>(create: (_) => ProductService(api)),
      Provider<CategoryService>(create: (_) => CategoryService(api)),
      Provider<DashboardService>(create: (_) => DashboardService(api)),
      Provider<HealthService>(create: (_) => HealthService(api)),
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider(
        create: (_) => HealthProvider(HealthService(api)),
      ),
      ChangeNotifierProvider(
        create: (_) => CategoryProvider(CategoryService(api)),
      ),
      ChangeNotifierProvider(
        create: (_) => ProductListProvider(ProductService(api)),
      ),
      ChangeNotifierProvider(
        create: (_) => DashboardProvider(DashboardService(api)),
      ),
      ChangeNotifierProvider(create: (_) => GlobalRefreshController()),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN');
  });

  test('AuthProvider logs in, restores CSRF token, and clears on logout', () async {
    final recorded = <http.BaseRequest>[];
    final api = _buildMockClient(recorded: recorded);
    final auth = AuthProvider(AuthService(api));

    await auth.checkSession();
    expect(auth.initializing, isFalse);
    expect(auth.authenticated, isFalse);

    await expectLater(
      () => auth.login(username: 'admin', password: 'wrong'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          'AUTH_INVALID_CREDENTIALS',
        ),
      ),
    );

    final user = await auth.login(username: 'nhanvien', password: 'staff1234');
    expect(user.isStaff, isTrue);
    expect(auth.isStaff, isTrue);
    expect(auth.isAdmin, isFalse);
    expect(api.csrfToken, 'csrf-staff');

    await auth.logout();
    expect(auth.authenticated, isFalse);
    expect(api.csrfToken, isNull);
  });

  testWidgets('LoginScreen shows error on bad credentials and signs in cleanly', (
    tester,
  ) async {
    final api = _buildMockClient();
    final auth = AuthProvider(AuthService(api));
    await auth.checkSession();

    await tester.pumpWidget(_wrapApp(api, auth, const LoginScreen()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(LoginScreen.usernameFieldKey), 'admin');
    await tester.enterText(find.byKey(LoginScreen.passwordFieldKey), 'badpass');
    await tester.tap(find.byKey(LoginScreen.submitButtonKey));
    await tester.pumpAndSettle();

    expect(find.byKey(LoginScreen.errorTextKey), findsOneWidget);
    expect(auth.authenticated, isFalse);

    await tester.enterText(
      find.byKey(LoginScreen.passwordFieldKey),
      'admin1234',
    );
    await tester.tap(find.byKey(LoginScreen.submitButtonKey));
    await tester.pumpAndSettle();

    expect(auth.authenticated, isTrue);
    expect(auth.isAdmin, isTrue);
  });

  testWidgets('Staff UI hides product/category mutation actions and Admin charts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final recorded = <http.BaseRequest>[];
    final api = _buildMockClient(recorded: recorded, initialRole: 'staff');
    final auth = AuthProvider(AuthService(api));
    await auth.checkSession();

    // Staff on ProductListScreen: no "Thêm sản phẩm", no row menu.
    await tester.pumpWidget(
      _wrapApp(api, auth, const AppShell(location: '/products', child: ProductListScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Thêm sản phẩm'), findsNothing);
    expect(find.byIcon(Icons.more_horiz_rounded), findsNothing);
    expect(find.byKey(const Key('shell-logout-button')), findsOneWidget);

    // Staff on CategoriesScreen: no "Thêm danh mục".
    await tester.pumpWidget(
      _wrapApp(api, auth, const AppShell(location: '/categories', child: CategoriesScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Thêm danh mục'), findsNothing);

    // Staff on DashboardScreen: no monthly charts and no call to /monthly-stats.
    await tester.pumpWidget(
      _wrapApp(api, auth, const AppShell(location: '/', child: DashboardScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(MonthlyChartsSection.sectionKey), findsNothing);
    expect(
      recorded.where((r) => r.url.path == '/api/dashboard/monthly-stats'),
      isEmpty,
    );
  });

  testWidgets('Admin Dashboard shows monthly movements and revenue bar charts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final recorded = <http.BaseRequest>[];
    final api = _buildMockClient(recorded: recorded, initialRole: 'admin');
    final auth = AuthProvider(AuthService(api));
    await auth.checkSession();

    await tester.pumpWidget(
      _wrapApp(api, auth, const AppShell(location: '/', child: DashboardScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(MonthlyChartsSection.sectionKey), findsOneWidget);
    expect(find.byKey(MonthlyChartsSection.movementsChartKey), findsOneWidget);
    expect(find.byKey(MonthlyChartsSection.revenueChartKey), findsOneWidget);
    expect(find.text('Đơn nhập – xuất kho theo tháng'), findsOneWidget);
    expect(find.text('Doanh số xuất kho theo tháng'), findsOneWidget);
    expect(find.text('T7/26'), findsNWidgets(2));
    expect(find.text('T8/26'), findsNWidgets(2));

    // Admin on ProductListScreen sees "Thêm sản phẩm" and row menu.
    await tester.pumpWidget(
      _wrapApp(api, auth, const AppShell(location: '/products', child: ProductListScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Thêm sản phẩm'), findsOneWidget);
    expect(find.byIcon(Icons.more_horiz_rounded), findsOneWidget);
  });

  testWidgets('Mobile AppBar (390x844) displays role pill and clear logout button', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final api = _buildMockClient(initialRole: 'staff');
    final auth = AuthProvider(AuthService(api));
    await auth.checkSession();

    await tester.pumpWidget(
      _wrapApp(api, auth, const AppShell(location: '/inventory', child: SizedBox())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nhân viên'), findsOneWidget);
    expect(find.text('Đăng xuất'), findsOneWidget);
    expect(find.byKey(const Key('shell-user-role-badge')), findsOneWidget);
    expect(find.byKey(const Key('shell-logout-button')), findsOneWidget);
  });
}
