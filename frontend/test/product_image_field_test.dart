import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_frontend/models/picked_image.dart';
import 'package:inventory_frontend/widgets/product_image.dart';
import 'package:inventory_frontend/widgets/product_image_field.dart';

/// 1x1 transparent PNG — decodable, so Image.memory exercises the real preview
/// path instead of the fallback.
final Uint8List previewBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

PickedImage picked() => PickedImage(
  bytes: previewBytes,
  filename: 'anh-san-pham.png',
  mimeType: 'image/png',
);

Widget wrap(Widget child) => MaterialApp(
  home: Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: child,
    ),
  ),
);

void main() {
  testWidgets('shows the current image and an enabled remove action', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        ProductImageField(
          mutationsEnabled: true,
          existingImageUrl:
              'https://res.cloudinary.com/demo/image/upload/v1/products/a.jpg',
          onPick: () {},
          onRemoveExisting: () {},
        ),
      ),
    );

    expect(find.byType(ProductImage), findsOneWidget);
    expect(find.text('Ảnh hiện tại'), findsOneWidget);

    final remove = tester.widget<OutlinedButton>(
      find.byKey(ProductImageField.removeButtonKey),
    );
    expect(remove.onPressed, isNotNull);
    expect(find.byKey(ProductImageField.previewOnlyNoteKey), findsNothing);
  });

  testWidgets('disables the remove action when mutations are off', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        ProductImageField(
          mutationsEnabled: false,
          existingImageUrl:
              'https://res.cloudinary.com/demo/image/upload/v1/products/a.jpg',
          onPick: () {},
          onRemoveExisting: () {},
        ),
      ),
    );

    final remove = tester.widget<OutlinedButton>(
      find.byKey(ProductImageField.removeButtonKey),
    );
    expect(remove.onPressed, isNull);
    expect(find.byKey(ProductImageField.previewOnlyNoteKey), findsOneWidget);
    expect(
      find.textContaining('Tính năng quản lý ảnh đang tắt'),
      findsOneWidget,
    );
  });

  testWidgets('previews a selected file and labels it preview-only', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        ProductImageField(
          mutationsEnabled: false,
          selectedImage: picked(),
          onPick: () {},
          onClearSelection: () {},
        ),
      ),
    );

    expect(find.byKey(ProductImageField.previewKey), findsOneWidget);
    expect(find.text('Ảnh mới đã chọn'), findsOneWidget);
    expect(find.text('anh-san-pham.png'), findsOneWidget);
    expect(find.byKey(ProductImageField.previewOnlyBadgeKey), findsOneWidget);
    expect(find.text('Chỉ xem trước'), findsOneWidget);
    expect(
      find.text('Ảnh chưa được tải lên và sẽ không được lưu.'),
      findsOneWidget,
    );
    expect(find.byKey(ProductImageField.uploadPendingKey), findsNothing);
  });

  testWidgets('previews a selected file and announces the pending upload', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        ProductImageField(
          mutationsEnabled: true,
          selectedImage: picked(),
          onPick: () {},
          onClearSelection: () {},
        ),
      ),
    );

    expect(find.byKey(ProductImageField.previewKey), findsOneWidget);
    expect(find.byKey(ProductImageField.uploadPendingKey), findsOneWidget);
    expect(
      find.text('Ảnh mới sẽ được tải lên khi bạn lưu sản phẩm.'),
      findsOneWidget,
    );
    expect(find.byKey(ProductImageField.previewOnlyBadgeKey), findsNothing);
  });

  testWidgets('surfaces validation errors from the picker', (tester) async {
    await tester.pumpWidget(
      wrap(
        ProductImageField(
          mutationsEnabled: true,
          error: 'Ảnh vượt quá 5 MB. Vui lòng chọn ảnh nhỏ hơn.',
          onPick: () {},
        ),
      ),
    );

    expect(
      find.text('Ảnh vượt quá 5 MB. Vui lòng chọn ảnh nhỏ hơn.'),
      findsOneWidget,
    );
  });

  testWidgets('shows the removal preview and an undo action', (tester) async {
    await tester.pumpWidget(
      wrap(
        ProductImageField(
          mutationsEnabled: true,
          existingImageUrl:
              'https://res.cloudinary.com/demo/image/upload/v1/products/a.jpg',
          removeExisting: true,
          onPick: () {},
          onUndoRemove: () {},
        ),
      ),
    );

    expect(find.text('Ảnh sẽ bị xóa'), findsWidgets);
    expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
    expect(
      find.byKey(ProductImageField.undoRemoveKey),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.undo_rounded), findsOneWidget);
  });
}
