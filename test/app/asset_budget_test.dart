import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps the download small as Store content grows (design §10): every
/// generated image has a size limit, and so does the whole images folder.
void main() {
  const kb = 1024;
  const backgroundLimit = 1800 * kb;
  const otherImageLimit = 400 * kb;
  const imagesTotalLimit = 14 * kb * kb;

  final images = Directory('assets/images')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.png'))
      .toList();

  test('there are images to check', () {
    expect(images, isNotEmpty);
  });

  test('each image stays under its limit', () {
    for (final file in images) {
      final path = file.path.replaceAll(r'\', '/');
      final limit = path.contains('/backgrounds/')
          ? backgroundLimit
          : otherImageLimit;
      expect(file.lengthSync(), lessThan(limit), reason: path);
    }
  });

  test('all images together stay under the budget', () {
    final total = images.fold<int>(0, (sum, f) => sum + f.lengthSync());
    expect(total, lessThan(imagesTotalLimit));
  });
}
