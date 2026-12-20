import 'dart:typed_data';

/// Hard client-side cap. The backend enforces the same limit and remains the
/// authority; this check only gives immediate feedback before an upload.
const int maxImageUploadBytes = 5 * 1024 * 1024;

const String imageEmptyMessage = 'Tệp ảnh rỗng hoặc không hợp lệ.';
const String imageTooLargeMessage =
    'Ảnh vượt quá 5 MB. Vui lòng chọn ảnh nhỏ hơn.';
const String imageUnsupportedMessage =
    'Chỉ hỗ trợ ảnh JPEG, PNG hoặc WebP.';

const String imageEmptyMessageEn = 'The image file is empty or invalid.';
const String imageTooLargeMessageEn =
    'Image exceeds 5 MB. Please choose a smaller file.';
const String imageUnsupportedMessageEn =
    'Only JPEG, PNG, or WebP images are supported.';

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
  const ImageValidationFailure(this.message, {this.code});

  final String message;
  final String? code;

  String localizedMessage({bool isEnglish = false}) {
    if (!isEnglish) return message;
    return switch (code) {
      'empty' => imageEmptyMessageEn,
      'too_large' => imageTooLargeMessageEn,
      'unsupported' => imageUnsupportedMessageEn,
      _ =>
        message == imageEmptyMessage
            ? imageEmptyMessageEn
            : message == imageTooLargeMessage
            ? imageTooLargeMessageEn
            : message == imageUnsupportedMessage
            ? imageUnsupportedMessageEn
            : message,
    };
  }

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
ImageFormat validateImageBytes(Uint8List bytes, {bool isEnglish = false}) {
  if (bytes.isEmpty) {
    throw ImageValidationFailure(
      isEnglish ? imageEmptyMessageEn : imageEmptyMessage,
      code: 'empty',
    );
  }
  if (bytes.length > maxImageUploadBytes) {
    throw ImageValidationFailure(
      isEnglish ? imageTooLargeMessageEn : imageTooLargeMessage,
      code: 'too_large',
    );
  }

  final format = detectImageFormat(bytes);
  if (format == null) {
    throw ImageValidationFailure(
      isEnglish ? imageUnsupportedMessageEn : imageUnsupportedMessage,
      code: 'unsupported',
    );
  }
  return format;
}
