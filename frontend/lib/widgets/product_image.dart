import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/product_image_url.dart';
import '../l10n/app_strings.dart';

typedef ProductImageProviderBuilder = ImageProvider Function(String url);

/// Product image with a consistent placeholder and graceful handling of
/// missing, empty, or broken URLs.
///
/// Thumbnails request a small Cloudinary transform; the detail view requests a
/// larger one. The stored URL is never modified.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.imageUrl,
    this.width = 48,
    this.height = 48,
    this.borderRadius = 10,
    this.fit = BoxFit.cover,
    this.targetWidth = 160,
    this.providerBuilder,
  });

  static const Key placeholderKey = Key('product-image-placeholder');
  static const Key brokenKey = Key('product-image-broken');

  final String? imageUrl;
  final double width;
  final double height;
  final double borderRadius;
  final BoxFit fit;
  final int? targetWidth;

  /// Optional provider factory (defaults to `NetworkImage`). Widget tests use
  /// it to force deterministic failures without real HTTP.
  final ProductImageProviderBuilder? providerBuilder;

  bool get _hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final radius = BorderRadius.circular(borderRadius);

    if (!_hasImage) {
      return _Placeholder(
        key: placeholderKey,
        width: width,
        height: height,
        borderRadius: radius,
        icon: Icons.image_outlined,
        tooltip: s.noImageTooltip,
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: Image(
        image: (providerBuilder ?? NetworkImage.new)(
          productImageUrl(imageUrl!, width: targetWidth),
        ),
        width: width,
        height: height,
        fit: fit,
        semanticLabel: s.imageSemanticLabel,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: AppColors.surfaceMuted,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return _Placeholder(
            key: brokenKey,
            width: width,
            height: height,
            borderRadius: radius,
            icon: Icons.broken_image_outlined,
            tooltip: s.imageBrokenTooltip,
          );
        },
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    super.key,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.icon,
    required this.tooltip,
  });

  final double width;
  final double height;
  final BorderRadius borderRadius;
  final IconData icon;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: borderRadius,
          border: Border.all(color: AppColors.border),
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: width <= 56 ? 20 : 40,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}
