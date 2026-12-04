import '../config/app_config.dart';

/// Builds a delivery URL for a product image.
///
/// Cloudinary URLs get an on-the-fly transform so list thumbnails stay small
/// and detail images stay crisp without changing the stored URL. Any other
/// host is returned untouched (the backend stores the canonical URL).
String productImageUrl(String url, {int? width}) {
  final trimmed = url.trim();
  if (trimmed.startsWith('/api/')) {
    return '${AppConfig.apiBaseUrl}$trimmed';
  }
  if (trimmed.isEmpty || width == null || width <= 0) {
    return trimmed;
  }

  final uri = Uri.tryParse(trimmed);
  if (uri == null ||
      uri.host != 'res.cloudinary.com' ||
      !trimmed.contains('/upload/')) {
    return trimmed;
  }

  // Never stack transforms when the stored URL already carries one.
  if (trimmed.contains('/upload/f_auto') ||
      RegExp(r'/upload/[^/]*w_\d+').hasMatch(trimmed)) {
    return trimmed;
  }

  return trimmed.replaceFirst(
    '/upload/',
    '/upload/f_auto,q_auto,w_$width/',
  );
}

