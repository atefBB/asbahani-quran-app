import 'package:flutter_test/flutter_test.dart';

import 'package:asbahani/data/mushaf_style.dart';
import 'package:asbahani/data/page_prefetch.dart';

void main() {
  test('prefetches the bounded neighbours of the open page', () {
    final controller = PagePrefetchController(totalPages: 10);
    addTearDown(controller.dispose);

    controller.update(1, style: MushafStyle.azrak);
    expect(controller.neighbors, [2]);

    controller.update(5, style: MushafStyle.azrak);
    expect(controller.neighbors, [4, 6]);

    controller.update(10, style: MushafStyle.qalon);
    expect(controller.neighbors, [9]);
  });

  test('page changes are announced to the overlay only', () {
    final controller = PagePrefetchController(totalPages: 20);
    addTearDown(controller.dispose);

    final targets = <({int page, MushafStyle style})>[];
    controller.target.addListener(() => targets.add(controller.target.value));

    controller.update(10, style: MushafStyle.asbahani);
    controller.update(10, style: MushafStyle.azrak);
    controller.update(11, style: MushafStyle.qalon);

    expect(targets, [
      (page: 10, style: MushafStyle.asbahani),
      (page: 10, style: MushafStyle.azrak),
      (page: 11, style: MushafStyle.qalon),
    ]);
  });

  test('persisted way indices map to the bundled mushaf styles', () {
    expect(MushafStyle.fromIndex(0), MushafStyle.azrak);
    expect(MushafStyle.fromIndex(1), MushafStyle.asbahani);
    expect(MushafStyle.fromIndex(2), MushafStyle.qalon);
    expect(MushafStyle.fromIndex(99), MushafStyle.asbahani);
    expect(MushafStyle.azrak.vectorAsset(7), 'assets/azrak/7.svg.vec');
    expect(MushafStyle.qalon.vectorAsset(7), 'assets/qalon/7.svg.vec');
    expect(MushafStyle.qalon.ayahJsonAsset('007'), 'assets/qalon_json/007.json');
    expect(MushafStyle.asbahani.isVector, isFalse);
  });
}
