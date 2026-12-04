import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inventory_frontend/core/network/api_client.dart';
import 'package:inventory_frontend/core/utils/image_validation.dart';
import 'package:inventory_frontend/models/picked_image.dart';
import 'package:inventory_frontend/models/product.dart';
import 'package:inventory_frontend/models/stock_status.dart';
import 'package:inventory_frontend/providers/category_provider.dart';
import 'package:inventory_frontend/providers/health_provider.dart';
import 'package:inventory_frontend/screens/products/product_form_dialog.dart';
import 'package:inventory_frontend/services/category_service.dart';
import 'package:inventory_frontend/services/health_service.dart';
import 'package:inventory_frontend/services/product_service.dart';
import 'package:inventory_frontend/widgets/product_image_field.dart';
import 'package:provider/provider.dart';

final Uint8List previewBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

final PickedImage picked = PickedImage(
  bytes: previewBytes,
  filename: 'anh-san-pham.png',
  mimeType: 'image/png',
);

http.Response jsonResponse(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

ApiClient buildClient({
  required bool imageUploadEnabled,
  List<http.Request>? requests,
  bool failImageUploadOnce = false,
}) {
  var imageFailuresRemaining = failImageUploadOnce ? 1 : 0;
  return ApiClient(
    baseUrl: 'http://test.local',
    client: MockClient((request) async {
      requests?.add(request);
      switch (request.url.path) {
        case '/api/health':
          return jsonResponse({
            'data': {
              'status': 'ok',
              'imageUpload': {'enabled': imageUploadEnabled},
            },
          });
        case '/api/categories':
          return jsonResponse({
            'data': [
              {
                'id': 1,
                'name': 'Thiết bị điện tử',
                'productCount': 2,
                'createdAt': '2026-11-03T08:00:00.000Z',
              },
            ],
          });
        case '/api/products':
          return jsonResponse({'data': productJson()});
        case '/api/products/7':
        case '/api/products/7/image':
          if (request.url.path.endsWith('/image') &&
              request.method == 'PUT' && imageFailuresRemaining > 0) {
            imageFailuresRemaining -= 1;
            return http.Response(
              jsonEncode({'error': {'code': 'IMAGE_PROCESSING_FAILED', 'message': 'Upload failed'}}),
              502,
              headers: {'content-type': 'application/json'},
            );
          }
          return jsonResponse({'data': productJson()});
        default:
          return jsonResponse({'data': null});
      }
    }),
  );
}

Map<String, dynamic> productJson() => {
  'id': 7,
  'sku': 'SP-007',
  'name': 'Bàn phím cơ',
  'categoryId': 1,
  'categoryName': 'Thiết bị điện tử',
  'description': null,
  'unitPrice': 1290000,
  'quantity': 3,
  'reorderLevel': 1,
  'stockStatus': 'IN_STOCK',
  'isActive': true,
  'createdAt': '2026-11-03T08:00:00.000Z',
  'updatedAt': '2026-11-03T08:00:00.000Z',
  'imageUrl': null,
};

Product productWithImage() => Product(
  id: 7,
  sku: 'SP-007',
  name: 'Bàn phím cơ',
  categoryId: 1,
  categoryName: 'Thiết bị điện tử',
  description: null,
  unitPrice: 1290000,
  quantity: 3,
  reorderLevel: 1,
  stockStatus: StockStatus.inStock,
  isActive: true,
  createdAt: DateTime(2026, 11, 3),
  updatedAt: DateTime(2026, 11, 3),
  imageUrl: 'https://res.cloudinary.com/demo/image/upload/v1/products/a.jpg',
);

Future<void> pumpForm(
  WidgetTester tester, {
  required bool imageUploadEnabled,
  ProductImagePicker? picker,
  Product? product,
  List<http.Request>? requests,
  bool failImageUploadOnce = false,
}) async {
  tester.view.physicalSize = const Size(1200, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final api = buildClient(
    imageUploadEnabled: imageUploadEnabled,
    requests: requests,
    failImageUploadOnce: failImageUploadOnce,
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ProductService>.value(value: ProductService(api)),
        ChangeNotifierProvider(
          create: (_) => CategoryProvider(CategoryService(api)),
        ),
        ChangeNotifierProvider(
          create: (_) => HealthProvider(HealthService(api)),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: ProductFormDialog(product: product, pickImage: picker),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('picking an image shows the local preview when uploads are on', (
    tester,
  ) async {
    await pumpForm(
      tester,
      imageUploadEnabled: true,
      picker: () async => picked,
    );

    await tester.tap(find.byKey(ProductImageField.pickButtonKey));
    await tester.pumpAndSettle();

    expect(find.byKey(ProductImageField.previewKey), findsOneWidget);
    expect(find.text('Ảnh mới đã chọn'), findsOneWidget);
    expect(find.byKey(ProductImageField.uploadPendingKey), findsOneWidget);
    expect(find.byKey(ProductImageField.previewOnlyBadgeKey), findsNothing);
  });

  testWidgets('picking an image is preview-only when uploads are off', (
    tester,
  ) async {
    await pumpForm(
      tester,
      imageUploadEnabled: false,
      picker: () async => picked,
    );

    await tester.tap(find.byKey(ProductImageField.pickButtonKey));
    await tester.pumpAndSettle();

    expect(find.byKey(ProductImageField.previewKey), findsOneWidget);
    expect(find.byKey(ProductImageField.previewOnlyBadgeKey), findsOneWidget);
    expect(find.text('Chỉ xem trước'), findsOneWidget);
    expect(find.byKey(ProductImageField.previewOnlyNoteKey), findsOneWidget);
    expect(find.byKey(ProductImageField.uploadPendingKey), findsNothing);
  });

  testWidgets('rejects an oversized image before any upload', (tester) async {
    await pumpForm(
      tester,
      imageUploadEnabled: true,
      picker: () async =>
          throw const ImageValidationFailure(imageTooLargeMessage),
    );

    await tester.tap(find.byKey(ProductImageField.pickButtonKey));
    await tester.pumpAndSettle();

    expect(find.text(imageTooLargeMessage), findsOneWidget);
    expect(find.byKey(ProductImageField.previewKey), findsNothing);
  });

  testWidgets('rejects an unsupported format before any upload', (
    tester,
  ) async {
    await pumpForm(
      tester,
      imageUploadEnabled: true,
      picker: () async =>
          throw const ImageValidationFailure(imageUnsupportedMessage),
    );

    await tester.tap(find.byKey(ProductImageField.pickButtonKey));
    await tester.pumpAndSettle();

    expect(find.text(imageUnsupportedMessage), findsOneWidget);
  });

  testWidgets('disables the remove-image action while uploads are off', (
    tester,
  ) async {
    await pumpForm(
      tester,
      imageUploadEnabled: false,
      product: productWithImage(),
    );

    final remove = tester.widget<OutlinedButton>(
      find.byKey(ProductImageField.removeButtonKey),
    );
    expect(remove.onPressed, isNull);
  });

  testWidgets('enables the remove-image action when uploads are on', (
    tester,
  ) async {
    await pumpForm(
      tester,
      imageUploadEnabled: true,
      product: productWithImage(),
    );

    final remove = tester.widget<OutlinedButton>(
      find.byKey(ProductImageField.removeButtonKey),
    );
    expect(remove.onPressed, isNotNull);
  });

  testWidgets('uploads the selected image on save when mutations are on', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await pumpForm(
      tester,
      imageUploadEnabled: true,
      product: productWithImage(),
      picker: () async => picked,
      requests: requests,
    );

    await tester.tap(find.byKey(ProductImageField.pickButtonKey));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lưu thay đổi'));
    await tester.tap(find.text('Lưu thay đổi'));
    await tester.pumpAndSettle();

    final imageRequests = requests
        .where((request) => request.url.path == '/api/products/7/image')
        .toList();
    expect(imageRequests, hasLength(1));
    expect(imageRequests.single.method, 'PUT');
    expect(imageRequests.single.headers.containsKey('x-admin-key'), isFalse);
  });

  testWidgets('creates a product then uploads its selected image', (tester) async {
    final requests = <http.Request>[];
    await pumpForm(
      tester,
      imageUploadEnabled: true,
      picker: () async => picked,
      requests: requests,
    );

    await tester.tap(find.byKey(ProductImageField.pickButtonKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'SP-NEW');
    await tester.enterText(find.byType(TextFormField).at(1), 'Sản phẩm mới');
    await tester.enterText(find.byType(TextFormField).at(2), '2');
    await tester.enterText(find.byType(TextFormField).at(3), '120000');
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thiết bị điện tử').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tạo sản phẩm').last);
    await tester.tap(find.text('Tạo sản phẩm').last);
    await tester.pumpAndSettle();

    final writes = requests.where((r) => r.method == 'POST' || r.method == 'PUT').toList();
    expect(writes.map((r) => r.url.path), ['/api/products', '/api/products/7/image']);
  });

  testWidgets('retries a failed image upload without creating a duplicate product', (tester) async {
    final requests = <http.Request>[];
    await pumpForm(
      tester,
      imageUploadEnabled: true,
      picker: () async => picked,
      requests: requests,
      failImageUploadOnce: true,
    );
    await tester.tap(find.byKey(ProductImageField.pickButtonKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'SP-RETRY');
    await tester.enterText(find.byType(TextFormField).at(1), 'Sản phẩm thử lại');
    await tester.enterText(find.byType(TextFormField).at(2), '2');
    await tester.enterText(find.byType(TextFormField).at(3), '120000');
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thiết bị điện tử').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tạo sản phẩm').last);
    await tester.tap(find.text('Tạo sản phẩm').last);
    await tester.pumpAndSettle();
    expect(find.text('Thử lưu ảnh lại'), findsOneWidget);

    await tester.ensureVisible(find.text('Thử lưu ảnh lại'));
    await tester.tap(find.text('Thử lưu ảnh lại'));
    await tester.pumpAndSettle();
    expect(requests.where((r) => r.url.path == '/api/products' && r.method == 'POST'), hasLength(1));
    expect(requests.where((r) => r.url.path == '/api/products/7/image' && r.method == 'PUT'), hasLength(2));
  });

  testWidgets('never uploads when mutations are off, even after picking', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await pumpForm(
      tester,
      imageUploadEnabled: false,
      product: productWithImage(),
      picker: () async => picked,
      requests: requests,
    );

    await tester.tap(find.byKey(ProductImageField.pickButtonKey));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lưu thay đổi'));
    await tester.tap(find.text('Lưu thay đổi'));
    await tester.pumpAndSettle();

    expect(
      requests.where((request) => request.url.path == '/api/products/7/image'),
      isEmpty,
    );
    expect(
      requests.where(
        (request) =>
            request.url.path == '/api/products/7' && request.method == 'PUT',
      ),
      hasLength(1),
    );
  });
}
