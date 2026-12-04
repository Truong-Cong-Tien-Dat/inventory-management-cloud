import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_frontend/core/utils/product_image_url.dart';
import 'package:inventory_frontend/widgets/product_image.dart';

Widget wrap(Widget child) {
  return MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  group('productImageUrl', () {
    test('resolves database image paths against the configured API origin', () {
      expect(
        productImageUrl('/api/products/7/image/file?v=123', width: 120),
        'http://localhost:3000/api/products/7/image/file?v=123',
      );
    });
    test('adds a Cloudinary transform for thumbnails', () {
      expect(
        productImageUrl(
          'https://res.cloudinary.com/demo/image/upload/v1/products/a.jpg',
          width: 160,
        ),
        'https://res.cloudinary.com/demo/image/upload/f_auto,q_auto,w_160/v1/products/a.jpg',
      );
    });

    test('does not stack transforms on already transformed URLs', () {
      const url =
          'https://res.cloudinary.com/demo/image/upload/f_auto,q_auto,w_320/v1/products/a.jpg';
      expect(productImageUrl(url, width: 960), url);
    });

    test('keeps non-Cloudinary URLs untouched', () {
      const url = 'https://cdn.example.com/a.jpg';
      expect(productImageUrl(url, width: 160), url);
      expect(productImageUrl('  $url  '), url);
    });

    test('returns an empty string for blank input', () {
      expect(productImageUrl('   ', width: 160), isEmpty);
    });
  });

  group('ProductImage widget', () {
    testWidgets('shows a placeholder when there is no image', (tester) async {
      await tester.pumpWidget(wrap(const ProductImage(imageUrl: null)));

      expect(find.byKey(ProductImage.placeholderKey), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('treats a blank URL as missing', (tester) async {
      await tester.pumpWidget(wrap(const ProductImage(imageUrl: '   ')));

      expect(find.byKey(ProductImage.placeholderKey), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('renders a thumbnail request for a Cloudinary image', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const ProductImage(
            imageUrl:
                'https://res.cloudinary.com/demo/image/upload/v1/products/a.jpg',
            width: 48,
            height: 48,
            targetWidth: 120,
          ),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      final provider = image.image as NetworkImage;
      expect(provider.url, contains('/upload/f_auto,q_auto,w_120/'));
      expect(find.byKey(ProductImage.placeholderKey), findsNothing);

      // flutter_test blocks real HTTP; drain the failed request so the test
      // does not leave pending image work behind.
      await tester.pumpAndSettle();
    });

    testWidgets('falls back to a broken placeholder for failing URLs', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          ProductImage(
            imageUrl:
                'https://res.cloudinary.com/demo/image/upload/missing.jpg',
            providerBuilder: (_) => const _FailingImageProvider(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byKey(ProductImage.brokenKey), findsOneWidget);
      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
      expect(find.byKey(ProductImage.placeholderKey), findsNothing);
    });
  });
}

/// Deterministic failing provider: reports the error on the next microtask so
/// `errorBuilder` runs without real HTTP or image decoding.
class _FailingImageProvider extends ImageProvider<_FailingImageProvider> {
  const _FailingImageProvider();

  @override
  Future<_FailingImageProvider> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<_FailingImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _FailingImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(
      Future<ImageInfo>.error(StateError('broken image')),
    );
  }
}
