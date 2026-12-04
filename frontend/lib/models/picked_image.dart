import 'dart:typed_data';

/// A validated image chosen locally in the browser. It only leaves the device
/// when the backend reports image mutations as enabled and the user saves.
class PickedImage {
  const PickedImage({
    required this.bytes,
    required this.filename,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String filename;
  final String mimeType;
}
