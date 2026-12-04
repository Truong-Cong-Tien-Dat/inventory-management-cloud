import 'package:image_picker/image_picker.dart';

import '../core/utils/image_validation.dart';
import '../models/picked_image.dart';

/// Thin wrapper around `image_picker` that validates the file before it can be
/// previewed or uploaded. Injectable so widget tests never open a file dialog.
class ImagePickerService {
  ImagePickerService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<PickedImage?> pick() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    final format = validateImageBytes(bytes);
    final name = file.name.trim().isEmpty
        ? 'product-image.${format.extension}'
        : file.name.trim();

    return PickedImage(
      bytes: bytes,
      filename: name,
      mimeType: format.mimeType,
    );
  }

  Future<PickedImage?> Function() get pickCallback => pick;
}
