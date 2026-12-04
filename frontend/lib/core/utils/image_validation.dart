import 'dart:typed_data';

/// Hard client-side cap. The backend enforces the same limit and remains the
/// authority; this check only gives immediate feedback before an upload.
const int maxImageUploadBytes = 5 * 1024 * 1024;

const String imageEmptyMessage = 'Tệp ảnh rỗng hoặc không hợp lệ.';
const String imageTooLargeMessage =
    'Ảnh vượt quá 5 MB. Vui lòng chọn ảnh nhỏ hơn.';
const String imageUnsupportedMessage =
    'Chỉ hỗ trợ ảnh JPEG, PNG hoặc WebP.';

enum ImageFormat { jpeg, png, webp }

extension ImageFormatDetails on ImageFormat {
  String get mimeType {
    return switch (this) {
      ImageFormat.jpeg => 'image/jpeg',
      ImageFormat.png => 'image/png',
      ImageFormat.webp => 'image/webp',
    };
  }

  String get extension {
    return switch (this) {
      ImageFormat.jpeg => 'jpg',
      ImageFormat.png => 'png',
      ImageFormat.webp => 'webp',
    };
  }

  String get label {
    return switch (this) {
      ImageFormat.jpeg => 'JPEG',
      ImageFormat.png => 'PNG',
      ImageFormat.webp => 'WebP',
    };
  }
}

/// Raised when the selected file cannot be used as a product image.
class ImageValidationFailure implements Exception {
  const ImageValidationFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Identifies the format using magic bytes (never the file extension or the
/// browser-provided MIME type, which are user controlled).
ImageFormat? detectImageFormat(Uint8List bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return ImageFormat.jpeg;
  }

  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A) {
    return ImageFormat.png;
  }

  if (bytes.length >= 12 &&
      bytes[0] == 0x52 && // R
      bytes[1] == 0x49 && // I
      bytes[2] == 0x46 && // F
      bytes[3] == 0x46 && // F
      bytes[8] == 0x57 && // W
      bytes[9] == 0x45 && // E
      bytes[10] == 0x42 && // B
      bytes[11] == 0x50) {
    return ImageFormat.webp;
  }

  return null;
}

/// Validates size and format. SVG and any other format are rejected even when
/// the file extension claims otherwise.
ImageFormat validateImageBytes(Uint8List bytes) {
  if (bytes.isEmpty) {
    throw const ImageValidationFailure(imageEmptyMessage);
  }
  if (bytes.length > maxImageUploadBytes) {
    throw const ImageValidationFailure(imageTooLargeMessage);
  }

  final format = detectImageFormat(bytes);
  if (format == null) {
    throw const ImageValidationFailure(imageUnsupportedMessage);
  }
  return format;
}
