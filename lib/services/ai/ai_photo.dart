import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';

enum AiPhotoProblem { tooLarge, unsupported }

class AiPhotoException implements Exception {
  const AiPhotoException(this.problem);
  final AiPhotoProblem problem;
}

/// Validates common mobile and browser image formats from their actual bytes
/// rather than relying on a filename or a platform's optional MIME type.
class AiPhoto {
  AiPhoto._(this.bytes, this.mimeType);

  static const maxBytes = 8 * 1024 * 1024;
  final Uint8List bytes;
  final String mimeType;

  factory AiPhoto.fromBytes(Uint8List bytes) {
    if (bytes.length > maxBytes) {
      throw const AiPhotoException(AiPhotoProblem.tooLarge);
    }
    bool starts(List<int> signature, [int offset = 0]) {
      if (bytes.length < offset + signature.length) return false;
      for (var i = 0; i < signature.length; i++) {
        if (bytes[offset + i] != signature[i]) return false;
      }
      return true;
    }

    final mime = switch (true) {
      _ when starts([0xff, 0xd8, 0xff]) => 'image/jpeg',
      _ when starts([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]) =>
        'image/png',
      _ when starts([0x52, 0x49, 0x46, 0x46]) &&
          starts([0x57, 0x45, 0x42, 0x50], 8) =>
        'image/webp',
      _ => throw const AiPhotoException(AiPhotoProblem.unsupported),
    };
    return AiPhoto._(bytes, mime);
  }
}

typedef AiPhotoPicker = Future<AiPhoto?> Function(ImageSource source);

Future<AiPhoto?> pickAiPhoto(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source, maxWidth: 1280, maxHeight: 1280, imageQuality: 80,
  );
  if (file == null) return null;
  if (await file.length() > AiPhoto.maxBytes) {
    throw const AiPhotoException(AiPhotoProblem.tooLarge);
  }
  final photo = AiPhoto.fromBytes(await file.readAsBytes());
  try {
    final codec = await ui.instantiateImageCodec(photo.bytes, targetWidth: 128);
    try {
      final frame = await codec.getNextFrame();
      frame.image.dispose();
    } finally {
      codec.dispose();
    }
  } catch (_) {
    throw const AiPhotoException(AiPhotoProblem.unsupported);
  }
  return photo;
}
