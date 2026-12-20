import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../l10n/app_strings.dart';
import '../models/picked_image.dart';
import 'product_image.dart';

/// Image section used by the product create/edit dialog.
///
/// Picking and local preview always work; the remove action and the actual
/// upload only run when the backend capability flag enables mutations. This
/// keeps production safe until real authentication exists — Flutter never
/// holds the admin key.
class ProductImageField extends StatelessWidget {
  const ProductImageField({
    super.key,
    required this.mutationsEnabled,
    this.existingImageUrl,
    this.selectedImage,
    this.removeExisting = false,
    this.busy = false,
    this.uploading = false,
    this.error,
    this.onPick,
    this.onClearSelection,
    this.onRemoveExisting,
    this.onUndoRemove,
  });

  static const Key previewKey = Key('product-image-preview');
  static const Key previewOnlyBadgeKey = Key('product-image-preview-only');
  static const Key previewOnlyNoteKey = Key('product-image-preview-note');
  static const Key pickButtonKey = Key('product-image-pick');
  static const Key clearButtonKey = Key('product-image-clear');
  static const Key undoRemoveKey = Key('product-image-undo-remove');
  static const Key removeButtonKey = Key('product-image-remove');
  static const Key uploadPendingKey = Key('product-image-upload-pending');

  final bool mutationsEnabled;
  final String? existingImageUrl;
  final PickedImage? selectedImage;
  final bool removeExisting;
  final bool busy;
  final bool uploading;
  final String? error;
  final VoidCallback? onPick;
  final VoidCallback? onClearSelection;
  final VoidCallback? onRemoveExisting;
  final VoidCallback? onUndoRemove;

  bool get _hasExisting =>
      existingImageUrl != null && existingImageUrl!.trim().isNotEmpty;

  String _title(AppStrings s) {
    if (selectedImage != null) return s.imageSelectedTitle;
    if (removeExisting) return s.imageWillRemoveTitle;
    if (_hasExisting) return s.imageCurrentTitle;
    return s.noImageTooltip;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Preview(
              existingImageUrl: existingImageUrl,
              selectedImage: selectedImage,
              removeExisting: removeExisting,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.productImageTitle,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    s.imageFormatsHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _title(s),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (selectedImage != null)
                    Text(
                      selectedImage!.filename,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.tonalIcon(
                        key: pickButtonKey,
                        onPressed: busy ? null : onPick,
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 17,
                        ),
                        label: Text(
                          selectedImage != null || _hasExisting
                              ? s.changeImage
                              : s.pickImage,
                        ),
                      ),
                      if (selectedImage != null)
                        TextButton.icon(
                          key: clearButtonKey,
                          onPressed: busy ? null : onClearSelection,
                          icon: const Icon(Icons.close_rounded, size: 16),
                          label: Text(s.clearSelectedImage),
                        ),
                      if (_hasExisting && !removeExisting)
                        Tooltip(
                          message: mutationsEnabled
                              ? s.removeImageTooltipEnabled
                              : s.removeImageTooltipDisabled,
                          child: OutlinedButton.icon(
                            key: removeButtonKey,
                            onPressed: (busy || !mutationsEnabled)
                                ? null
                                : onRemoveExisting,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                            ),
                            label: Text(s.removeImage),
                          ),
                        ),
                      if (removeExisting)
                        TextButton.icon(
                          key: undoRemoveKey,
                          onPressed: busy ? null : onUndoRemove,
                          icon: const Icon(Icons.undo_rounded, size: 16),
                          label: Text(s.undoRemoveImage),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (uploading) ...[
          const SizedBox(height: 10),
          const LinearProgressIndicator(),
          const SizedBox(height: 6),
          Text(s.uploadingImage),
        ],
        if (selectedImage != null && mutationsEnabled && !uploading) ...[
          const SizedBox(height: 10),
          Text(
            s.uploadPendingHint,
            key: uploadPendingKey,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
        if (selectedImage != null && !mutationsEnabled) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              _Badge(
                key: previewOnlyBadgeKey,
                label: s.previewOnlyBadge,
                color: AppColors.warning,
                background: AppColors.warningSoft,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.previewOnlyHint,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (!mutationsEnabled) ...[
          const SizedBox(height: 10),
          Container(
            key: previewOnlyNoteKey,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.infoSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.info.withValues(alpha: 0.25)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 17,
                  color: AppColors.info,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.imageDisabledNote,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(
            error!,
            style: const TextStyle(fontSize: 12, color: AppColors.danger),
          ),
        ],
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.existingImageUrl,
    required this.selectedImage,
    required this.removeExisting,
  });

  final String? existingImageUrl;
  final PickedImage? selectedImage;
  final bool removeExisting;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    const size = 112.0;

    if (selectedImage != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          selectedImage!.bytes,
          key: ProductImageField.previewKey,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _fallback(
            icon: Icons.broken_image_outlined,
            label: s.imageUnreadable,
          ),
        ),
      );
    }

    if (removeExisting) {
      return _fallback(
        icon: Icons.delete_outline_rounded,
        label: s.imageWillRemoveTitle,
        color: AppColors.danger,
      );
    }

    return ProductImage(
      imageUrl: existingImageUrl,
      width: size,
      height: size,
      borderRadius: 12,
      targetWidth: 240,
    );
  }

  Widget _fallback({
    required IconData icon,
    required String label,
    Color color = AppColors.textMuted,
  }) {
    return Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: color),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    super.key,
    required this.label,
    required this.color,
    required this.background,
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.visibility_outlined, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
