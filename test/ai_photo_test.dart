import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarai_saathi/models/crop_model.dart';
import 'package:zarai_saathi/services/ai/ai_photo.dart';
import 'package:zarai_saathi/widgets/common/farm_photos.dart';

void main() {
  test('photo MIME type is inferred from bytes, not filename', () {
    expect(AiPhoto.fromBytes(Uint8List.fromList([0xff, 0xd8, 0xff])).mimeType,
        'image/jpeg');
    expect(AiPhoto.fromBytes(Uint8List.fromList(
      [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a],
    )).mimeType, 'image/png');
    expect(AiPhoto.fromBytes(Uint8List.fromList(
      [0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50],
    )).mimeType, 'image/webp');
  });

  test('unsupported and oversized photos are rejected before sending', () {
    expect(
      () => AiPhoto.fromBytes(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<AiPhotoException>().having(
        (e) => e.problem, 'problem', AiPhotoProblem.unsupported)),
    );
    expect(
      () => AiPhoto.fromBytes(Uint8List(AiPhoto.maxBytes + 1)),
      throwsA(isA<AiPhotoException>().having(
        (e) => e.problem, 'problem', AiPhotoProblem.tooLarge)),
    );
  });

  test('all photo assets exist and are JPEGs within the offline asset budget', () {
    var totalBytes = 0;
    for (final path in [
      FarmPhotos.landscape,
      FarmPhotos.irrigation,
      ...CropType.values.map(FarmPhotos.crop),
    ]) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: path);
      final bytes = file.readAsBytesSync();
      expect(AiPhoto.fromBytes(bytes).mimeType, 'image/jpeg', reason: path);
      totalBytes += bytes.length;
    }
    expect(totalBytes, lessThan(1024 * 1024));
  });
}
