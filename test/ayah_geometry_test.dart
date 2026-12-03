import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:asbahani/data/ayah_geometry.dart';

import 'helpers/page_manifest.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final pageCount = quranPageCount();

  test('parses real azrak page geometry and hit-tests', () async {
    for (final page in [1, 2, 10, 100, 300, pageCount]) {
      final g = await AyahPageGeometry.load(page);
      expect(g.ayahs, isNotEmpty, reason: 'page $page should have ayahs');
      expect(g.viewBox.width, greaterThan(0));
      expect(g.viewBox.height, greaterThan(0));
      for (final a in g.ayahs) {
        expect(a.polygons, isNotEmpty);
        for (final p in a.polygons) {
          expect(p.length, greaterThanOrEqualTo(3));
        }
      }
    }
  });

  test('JSON hit layer matches the polygons embedded in the SVGs', () async {
    // The hit layer comes from `assets/warsh_json`; the raw SVGs are kept as
    // test fixtures while the app bundles only their compiled .svg.vec files.
    // Their polygons must still agree.
    for (final page in [1, 2, 3, 15, 106, 300, pageCount]) {
      final fromJson = await AyahPageGeometry.load(page);
      final svg = await File('test/fixtures/azrak/$page.svg').readAsString();
      final fromSvg = AyahPageGeometry.parse(svg);

      expect(fromJson.viewBox, fromSvg.viewBox,
          reason: 'viewBox for page $page must match the rendered SVG');
      expect(fromJson.ayahs.length, fromSvg.ayahs.length,
          reason: 'ayah count for page $page');

      for (var i = 0; i < fromJson.ayahs.length; i++) {
        final a = fromJson.ayahs[i];
        final b = fromSvg.ayahs[i];
        expect(a.surah, b.surah, reason: 'page $page ayah #$i surah');
        expect(a.ayah, b.ayah, reason: 'page $page ayah #$i ayah');
        expect(a.polygons, equals(b.polygons),
            reason: 'page $page ayah #$i polygons');
      }
    }
  });

  test('all compiled azrak display assets are present', () {
    final pageCount = quranPageCount();
    for (var page = 1; page <= pageCount; page++) {
      final asset = File('assets/azrak/$page.svg.vec');
      expect(asset.existsSync(), isTrue,
          reason: 'missing compiled display asset for page $page');
      expect(asset.lengthSync(), greaterThan(0),
          reason: 'empty compiled display asset for page $page');
    }
  });

  test('loads surah-specific hit layers', () async {
    final g = await AyahPageGeometry.loadKey('106-surah4');
    expect(g.ayahs, isNotEmpty);
    expect(g.ayahs.first.surah, 4);
    expect(g.viewBox.height, closeTo(185.25, 0.01));
    expect(g.viewBox.left, closeTo(-6, 0.01));
    expect(g.findAyah(4, 175), isNotNull);
  });

  test('uses cropped variants only when the surah starts at the page top',
      () async {
    expect(await AyahPageGeometry.variantKeyFor(587, 82), '587-surah82');
    expect(await AyahPageGeometry.variantKeyFor(591, 86), '591-surah86');
    expect(await AyahPageGeometry.variantKeyFor(603, 109), '603-surah109');
    expect(await AyahPageGeometry.variantKeyFor(604, 112), '604-surah112');
    // Mid-page starts keep the full page.
    expect(await AyahPageGeometry.variantKeyFor(267, 16), isNull);
    expect(await AyahPageGeometry.variantKeyFor(106, 5), isNull);
    expect(await AyahPageGeometry.variantKeyFor(566, 69), isNull);
    // Surahs continuing from the previous page also keep the full page, even
    // when their crop happens to start at the top (page 566 surah 68).
    expect(await AyahPageGeometry.variantKeyFor(106, 4), isNull);
    expect(await AyahPageGeometry.variantKeyFor(267, 15), isNull);
    expect(await AyahPageGeometry.variantKeyFor(566, 68), isNull);
    expect(await AyahPageGeometry.variantKeyFor(106, 6), isNull);
    expect(await AyahPageGeometry.variantKeyFor(1, 1), isNull);
  });

  test('audits every surah variant against its page-start data', () async {
    final viewBoxes = jsonDecode(
            File('assets/warsh_json/viewboxes.json').readAsStringSync())
        as Map<String, dynamic>;
    final chapters =
        jsonDecode(File('assets/chapters.json').readAsStringSync())
            as List<dynamic>;
    final startPage = <int, int>{
      for (final raw in chapters)
        (raw as Map<String, dynamic>)['id'] as int:
            raw['page'] as int,
    };

    var variants = 0;
    var used = 0;
    for (final entry in viewBoxes.entries) {
      final match = RegExp(r'^(\d{3})-surah(\d+)$').firstMatch(entry.key);
      if (match == null) continue;
      variants++;
      final page = int.parse(match.group(1)!);
      final surah = int.parse(match.group(2)!);
      final top = (entry.value as List<dynamic>)[1] as num;
      final startsOnPage = startPage[surah] == page;
      final expected = top <= 1 && startsOnPage;
      expect(
        await AyahPageGeometry.variantKeyFor(page, surah),
        expected ? entry.key : isNull,
        reason: '${entry.key} top=$top startsOnPage=$startsOnPage',
      );
      if (expected) used++;
    }
    expect(variants, 118);
    expect(used, 6);
  });

  test('all compiled surah variant display assets are present', () async {
    final decoded = jsonDecode(
      await rootBundle.loadString('assets/warsh_json/viewboxes.json'),
    ) as Map<String, dynamic>;
    final keys = decoded.keys.where((key) => key.contains('-surah')).toList();
    expect(keys, hasLength(118));
    for (final key in keys) {
      final asset = File('assets/azrak/$key.svg.vec');
      expect(asset.existsSync(), isTrue,
          reason: 'missing compiled display asset for $key');
      expect(asset.lengthSync(), greaterThan(0),
          reason: 'empty compiled display asset for $key');
    }
  });

  test('parses both upstream polygon encodings', () {
    final pairs = AyahPageGeometry.parsePolygon('1,2 3,4 5,6');
    expect(pairs, hasLength(1));
    expect(pairs.single, equals(const [Offset(1, 2), Offset(3, 4), Offset(5, 6)]));

    final path = AyahPageGeometry.parsePolygon('M 0 0 L 1 0 L 1 1 Z');
    expect(path, hasLength(1));
    expect(path.single, equals(const [Offset(0, 0), Offset(1, 0), Offset(1, 1)]));
  });

  test('findAt returns first ayah polygon for page 1', () async {
    final g = await AyahPageGeometry.load(1);
    final ayah = g.findAt(g.viewBox.center.dx, g.viewBox.center.dy);
    expect(ayah, isNotNull);
    expect(ayah!.surah, 1);
  });

  test('findAt returns null below the ayah bands', () async {
    final g = await AyahPageGeometry.load(1);
    final ayah = g.findAt(g.viewBox.center.dx, g.viewBox.bottom);
    // bottom edge of page 1 has no ayah polygon areas in the sample
    expect(ayah, isNull);
  });

  test('pathFor maps an ayah to screen space for highlight overlay', () async {
    final g = await AyahPageGeometry.load(1);
    final path = g.pathFor(1, 1, const Size(400, 600));
    expect(path.computeMetrics().isNotEmpty, isTrue);
    final empty = g.pathFor(999, 999, const Size(400, 600));
    expect(empty.computeMetrics().isEmpty, isTrue);
  });

  test('roundedPolygonPath cuts each square corner', () {
    const square = [
      Offset(0, 0),
      Offset(100, 0),
      Offset(100, 100),
      Offset(0, 100),
    ];
    final rounded = roundedPolygonPath(square, 10);
    expect(rounded.computeMetrics().isNotEmpty, isTrue);
    // The corner point must be cut away by the fillet...
    expect(rounded.contains(const Offset(0, 0)), isFalse);
    // ...while the center of the band must stay covered.
    expect(rounded.contains(const Offset(50, 50)), isTrue);
    // Without rounding, the unmodified polygon still covers the corner.
    expect(
        roundedPolygonPath(square, 0).contains(const Offset(0, 0)), isTrue);
  });
}