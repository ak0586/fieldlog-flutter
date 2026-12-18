import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Copy the result before the system can clear the picker's temporary file.
Future<Uint8List?> pickShopPhoto(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1280,
    maxHeight: 1280,
    imageQuality: 78,
    requestFullMetadata: false,
  );
  if (file == null) return null; // Cancelling keeps the current selection.

  // Leave headroom for Android's SQLite cursor when reading a single photo.
  if (await file.length() > 1024 * 1024) {
    throw const FormatException('Choose a smaller photo (up to 1 MB).');
  }
  return file.readAsBytes();
}
