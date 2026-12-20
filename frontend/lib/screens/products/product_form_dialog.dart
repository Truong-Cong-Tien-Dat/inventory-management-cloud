import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_validation.dart';
import '../../core/utils/validators.dart';
import '../../l10n/app_strings.dart';
import '../../models/category.dart';
import '../../models/picked_image.dart';
import '../../models/product.dart';
import '../../models/product_input.dart';
import '../../providers/category_provider.dart';
import '../../providers/health_provider.dart';
import '../../services/image_picker_service.dart';
import '../../services/product_service.dart';
import '../../widgets/product_image_field.dart';

typedef ProductImagePicker = Future<PickedImage?> Function();

enum ProductImageOutcome { none, uploaded, removed, previewOnly, failed }

/// Outcome of the create/edit dialog. The product may be saved while the image
/// step is skipped (capability disabled) or fails, so both are reported
/// separately and honestly to the user.
class ProductFormResult {
  const ProductFormResult({
    required this.saved,
    this.imageOutcome = ProductImageOutcome.none,
    this.imageError,
  });

  final bool saved;
  final ProductImageOutcome imageOutcome;
  final String? imageError;

  bool get hasImageFailure => imageOutcome == ProductImageOutcome.failed;

  String message({required bool created}) =>
      localizedMessage(AppStrings.vi, created: created);

  String localizedMessage(AppStrings s, {required bool created}) {
    return s.productSavedMessage(
      created: created,
      outcome: imageOutcome.name,
      imageError: imageError,
    );
  }
}

Future<ProductFormResult?> showProductFormDialog(
  BuildContext context, {
  Product? product,
}) {
  return showDialog<ProductFormResult>(
    context: context,
    barrierDismissible: false,
    builder: (context) => ProductFormDialog(product: product),
  );
}

class ProductFormDialog extends StatefulWidget {
  const ProductFormDialog({super.key, this.product, this.pickImage});

  final Product? product;

  /// Injectable picker used by widget tests. Production uses `image_picker`.
  final ProductImagePicker? pickImage;

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _skuController;
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _reorderController;
  late final TextEditingController _descriptionController;

  int? _categoryId;
  bool _submitting = false;
  String? _serverError;
  String? _skuError;
  String? _categoryError;
  PickedImage? _pickedImage;
  bool _removeExistingImage = false;
  Product? _savedAfterImageFailure;
  bool _retryingImage = false;
  bool _uploadingImage = false;
  String? _imageError;
  late final ProductImagePicker _pickImage;

  bool get _isEditing =>
      widget.product != null || _savedAfterImageFailure != null;

  @override
  void initState() {
    super.initState();
    _pickImage = widget.pickImage ?? ImagePickerService().pick;
    final product = widget.product;
    _skuController = TextEditingController(text: product?.sku ?? '');
    _nameController = TextEditingController(text: product?.name ?? '');
    _priceController = TextEditingController(
      text: product == null ? '' : AppFormatters.inputNumber(product.unitPrice),
    );
    _reorderController = TextEditingController(
      text: product?.reorderLevel.toString() ?? '',
    );
    _descriptionController = TextEditingController(
      text: product?.description ?? '',
    );
    _categoryId = product?.categoryId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<CategoryProvider>();
      if (provider.categories.isEmpty) provider.load();

      // Capability detection is read-only and secret-free. Until it answers,
      // image mutations stay disabled (safe default).
      final health = context.read<HealthProvider>();
      if (health.online == null && !health.checking) health.check();
    });
  }

  @override
  void dispose() {
    _skuController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _reorderController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImageFile() async {
    final s = AppStrings.read(context);
    setState(() => _imageError = null);
    try {
      final picked = await _pickImage();
      if (!mounted || picked == null) return;
      setState(() {
        _pickedImage = picked;
        _removeExistingImage = false;
      });
    } on ImageValidationFailure catch (error) {
      if (!mounted) return;
      setState(
        () => _imageError = error.localizedMessage(isEnglish: s.isEnglish),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _imageError = s.readImageError);
    }
  }

  Future<(ProductImageOutcome, String?)> _applyImageChange(
    ProductService service,
    int productId,
    bool mutationsEnabled,
    AppStrings s,
  ) async {
    if (_pickedImage == null && !_removeExistingImage) {
      return (ProductImageOutcome.none, null);
    }
    if (!mutationsEnabled) {
      return (ProductImageOutcome.previewOnly, null);
    }

    try {
      if (_pickedImage != null) {
        await service.uploadImage(
          productId,
          bytes: _pickedImage!.bytes,
          filename: _pickedImage!.filename,
          contentType: _pickedImage!.mimeType,
        );
        return (ProductImageOutcome.uploaded, null);
      }

      await service.removeImage(productId);
      return (ProductImageOutcome.removed, null);
    } on ApiException catch (error) {
      if ((error.code == 'IMAGE_UNAUTHORIZED' ||
              error.code == 'IMAGE_CSRF_INVALID') &&
          mounted) {
        await context.read<HealthProvider>().check();
      }
      return (
        ProductImageOutcome.failed,
        error.localizedMessage(isEnglish: s.isEnglish),
      );
    } catch (_) {
      return (ProductImageOutcome.failed, s.updateImageError);
    }
  }

  Future<void> _submit() async {
    final s = AppStrings.read(context);
    setState(() {
      _serverError = null;
      _skuError = null;
      _categoryError = null;
      _imageError = null;
    });

    final formValid = _formKey.currentState?.validate() ?? false;
    if (_categoryId == null) {
      setState(() => _categoryError = s.categoryRequiredError);
      return;
    }
    if (!formValid) return;

    setState(() => _submitting = true);

    final input = ProductInput(
      sku: _skuController.text,
      name: _nameController.text,
      categoryId: _categoryId!,
      description: _descriptionController.text,
      unitPrice: double.parse(_priceController.text.trim()),
      reorderLevel: int.parse(_reorderController.text.trim()),
    );

    try {
      final service = context.read<ProductService>();
      final mutationsEnabled = context.read<HealthProvider>().imageUploadEnabled;
      final existing = _savedAfterImageFailure ?? widget.product;
      final saved = existing != null
          ? await service.update(existing.id, input)
          : await service.create(input);

      if (mounted &&
          mutationsEnabled &&
          (_pickedImage != null || _removeExistingImage)) {
        setState(() => _uploadingImage = true);
      }
      final (imageOutcome, imageError) = await _applyImageChange(
        service,
        saved.id,
        mutationsEnabled,
        s,
      );
      if (!mounted) return;
      if (imageOutcome == ProductImageOutcome.failed) {
        setState(() {
          _savedAfterImageFailure = saved;
          _retryingImage = true;
          _uploadingImage = false;
          _serverError = s.partialSaveError(
            imageError ?? (s.isEnglish ? 'unknown error' : 'lỗi không xác định'),
          );
        });
        return;
      }
      Navigator.of(context).pop(
        ProductFormResult(
          saved: true,
          imageOutcome: imageOutcome,
          imageError: imageError,
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        final msg = error.localizedMessage(isEnglish: s.isEnglish);
        if (error.code == 'DUPLICATE_SKU') {
          _skuError = msg;
        } else if (error.code == 'CATEGORY_NOT_FOUND') {
          _categoryError = msg;
        } else {
          _skuError = error.fieldError('sku', isEnglish: s.isEnglish);
          _categoryError = error.fieldError(
            'categoryId',
            isEnglish: s.isEnglish,
          );
          _serverError = msg;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _serverError = s.saveProductError);
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
          _uploadingImage = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();
    final health = context.watch<HealthProvider>();
    final s = AppStrings.of(context);
    final mutationsEnabled = health.imageUploadEnabled;
    final categories = categoryProvider.categories;
    final noCategories = !categoryProvider.loading && categories.isEmpty;
    final size = MediaQuery.sizeOf(context);

    return Dialog(
      insetPadding: EdgeInsets.all(size.width < 700 ? 12 : 28),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: size.height * 0.92,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.inventory_2_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEditing ? s.editProductTitle : s.addProduct,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isEditing
                                ? s.editProductSubtitle
                                : s.addProductSubtitle,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: s.close,
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (categoryProvider.loading && categories.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                if (noCategories) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.warningSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.warning,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.noCategoriesWarning,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop(false);
                            context.go('/categories');
                          },
                          child: Text(s.createCategory),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                ProductImageField(
                  mutationsEnabled: mutationsEnabled,
                  existingImageUrl: widget.product?.imageUrl,
                  selectedImage: _pickedImage,
                  removeExisting: _removeExistingImage,
                  busy: _submitting,
                  uploading: _uploadingImage,
                  error: _imageError,
                  onPick: _pickImageFile,
                  onClearSelection: () {
                    setState(() => _pickedImage = null);
                  },
                  onRemoveExisting: () {
                    setState(() {
                      _removeExistingImage = true;
                      _pickedImage = null;
                    });
                  },
                  onUndoRemove: () {
                    setState(() => _removeExistingImage = false);
                  },
                ),
                const Divider(height: 28),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final twoColumns = constraints.maxWidth >= 560;
                    final skuField = TextFormField(
                      controller: _skuController,
                      enabled: !_submitting,
                      textCapitalization: TextCapitalization.characters,
                      onChanged: (_) {
                        if (_skuError != null) setState(() => _skuError = null);
                      },
                      validator: (value) =>
                          _skuError ??
                          AppValidators.sku(value, isEnglish: s.isEnglish),
                      decoration: InputDecoration(
                        labelText: s.skuRequiredLabel,
                        hintText: s.skuHint,
                      ),
                    );
                    final nameField = TextFormField(
                      controller: _nameController,
                      enabled: !_submitting,
                      validator: (value) =>
                          AppValidators.name(value, isEnglish: s.isEnglish),
                      decoration: InputDecoration(
                        labelText: s.productNameRequiredLabel,
                        hintText: s.productNameHint,
                      ),
                    );

                    return Column(
                      children: [
                        if (twoColumns)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: skuField),
                              const SizedBox(width: 14),
                              Expanded(child: nameField),
                            ],
                          )
                        else ...[
                          skuField,
                          const SizedBox(height: 14),
                          nameField,
                        ],
                        const SizedBox(height: 14),
                        if (twoColumns)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _categoryField(categories, s)),
                              const SizedBox(width: 14),
                              Expanded(child: _reorderField(s)),
                            ],
                          )
                        else ...[
                          _categoryField(categories, s),
                          const SizedBox(height: 14),
                          _reorderField(s),
                        ],
                        const SizedBox(height: 14),
                        if (twoColumns)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _priceField(s)),
                              const SizedBox(width: 14),
                              const Expanded(child: SizedBox()),
                            ],
                          )
                        else
                          _priceField(s),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _descriptionController,
                          enabled: !_submitting,
                          maxLines: 4,
                          maxLength: 2000,
                          validator: (value) => AppValidators.description(
                            value,
                            isEnglish: s.isEnglish,
                          ),
                          decoration: InputDecoration(
                            labelText: s.descriptionLabel,
                            hintText: s.descriptionHint,
                            alignLabelWithHint: true,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                if (_serverError != null) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.dangerSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.danger,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _serverError!,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: Text(s.cancel),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _submitting || noCategories ? null : _submit,
                      icon: _submitting
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined, size: 18),
                      label: Text(
                        _retryingImage
                            ? s.retrySaveImage
                            : _isEditing
                            ? s.saveChanges
                            : s.createProduct,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _categoryField(List<Category> categories, AppStrings s) {
    final hasSelectedCategory = categories.any(
      (category) => category.id == _categoryId,
    );
    return DropdownButtonFormField<int>(
      key: ValueKey('category-${categories.length}-${_categoryId ?? 'none'}'),
      initialValue: hasSelectedCategory ? _categoryId : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: s.categoryRequiredLabel,
        errorText: _categoryError,
      ),
      items: [
        for (final category in categories)
          DropdownMenuItem<int>(
            value: category.id,
            child: Text(
              s.categoryDisplayName(category.name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: _submitting
          ? null
          : (value) {
              setState(() {
                _categoryId = value;
                _categoryError = null;
              });
            },
      validator: (value) => value == null ? s.categoryRequiredError : null,
    );
  }

  Widget _reorderField(AppStrings s) {
    return TextFormField(
      controller: _reorderController,
      enabled: !_submitting,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: (value) =>
          AppValidators.reorderLevel(value, isEnglish: s.isEnglish),
      decoration: InputDecoration(
        labelText: s.reorderRequiredLabel,
        hintText: s.reorderHint,
      ),
    );
  }

  Widget _priceField(AppStrings s) {
    return TextFormField(
      controller: _priceController,
      enabled: !_submitting,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: (value) =>
          AppValidators.unitPrice(value, isEnglish: s.isEnglish),
      decoration: InputDecoration(
        labelText: s.priceRequiredLabel,
        hintText: s.priceHint,
      ),
    );
  }
}
