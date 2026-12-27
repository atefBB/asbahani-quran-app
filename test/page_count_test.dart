import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'helpers/page_manifest.dart';

void main() {
  test('declared page count matches all bundled mushaf styles', () {
    final count = quranPageCount();
    expect(count, greaterThan(0));

    for (var page = 1; page <= count; page++) {
      final padded = page.toString().padLeft(3, '0');
      expect(File('assets/quran_pages/$page.webp').existsSync(), isTrue,
          reason: 'missing Asbahani page $page');
      expect(File('assets/azrak/$page.svg.vec').existsSync(), isTrue,
          reason: 'missing Warsh page $page');
      expect(File('assets/qalon/$page.svg.vec').existsSync(), isTrue,
          reason: 'missing Qaloon page $page');
      expect(File('assets/warsh_json/$padded.json').existsSync(), isTrue,
          reason: 'missing Warsh ayah layer $padded');
      expect(File('assets/qalon_json/$padded.json').existsSync(), isTrue,
          reason: 'missing Qaloon ayah layer $padded');
    }
    expect(File('assets/warsh_json/viewboxes.json').existsSync(), isTrue);
    expect(File('assets/qalon_json/viewboxes.json').existsSync(), isTrue);
  });
}
