import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_frontend/core/utils/image_validation.dart';

Uint8List bytes(List<int> values) => Uint8List.fromList(values);

final jpegBytes = bytes([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46]);
final pngBytes = bytes([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
]);
final webpBytes = bytes([
  0x52,
  0x49,
  0x46,
  0x46,
  0x24,
  0x00,
  0x00,
  0x00,
  0x57,
  0x45,
  0x42,
  0x50,
]);
final svgBytes = bytes('<svg xmlns="http://www.w3.org/2000/svg"></svg>'.codeUnits);

void main() {
  group('detectImageFormat', () {
    test('detects JPEG, PNG, and WebP magic bytes', () {
      expect(detectImageFormat(jpegBytes), ImageFormat.jpeg);
      expect(detectImageFormat(pngBytes), ImageFormat.png);
      expect(detectImageFormat(webpBytes), ImageFormat.webp);
    });

    test('rejects SVG and unknown bytes even with an image-like name', () {
      expect(detectImageFormat(svgBytes), isNull);
      expect(detectImageFormat(bytes([1, 2, 3, 4])), isNull);
      expect(detectImageFormat(Uint8List(0)), isNull);
    });
  });

  group('validateImageBytes', () {
    test('accepts supported formats and returns their MIME type', () {
      expect(validateImageBytes(jpegBytes).mimeType, 'image/jpeg');
      expect(validateImageBytes(pngBytes).mimeType, 'image/png');
      expect(validateImageBytes(webpBytes).mimeType, 'image/webp');
    });

    test('accepts a file exactly at the 5 MB limit', () {
      final atLimit = Uint8List(maxImageUploadBytes)
        ..setRange(0, 8, pngBytes);
      expect(validateImageBytes(atLimit), ImageFormat.png);
    });

    test('rejects files larger than 5 MB', () {
      final tooLarge = Uint8List(maxImageUploadBytes + 1)
        ..setRange(0, 8, pngBytes);

      expect(
        () => validateImageBytes(tooLarge),
        throwsA(
          isA<ImageValidationFailure>().having(
            (error) => error.message,
            'message',
            imageTooLargeMessage,
          ),
        ),
      );
    });

    test('rejects empty files', () {
      expect(
        () => validateImageBytes(Uint8List(0)),
        throwsA(
          isA<ImageValidationFailure>().having(
            (error) => error.message,
            'message',
            imageEmptyMessage,
          ),
        ),
      );
    });

    test('rejects SVG content', () {
      expect(
        () => validateImageBytes(svgBytes),
        throwsA(
          isA<ImageValidationFailure>().having(
            (error) => error.message,
            'message',
            imageUnsupportedMessage,
          ),
        ),
      );
    });
  });
}
