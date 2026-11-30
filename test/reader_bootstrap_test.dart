import 'package:asbahani/data/reader_bootstrap.dart';
import 'package:flutter_test/flutter_test.dart';

ReaderBootstrap _bootstrapWith({
  required Future<List<dynamic>> Function() ayahs,
  Future<List<dynamic>> Function()? chapters,
  Future<List> Function()? pagesIndex,
  Future<ReaderPrefs> Function()? preferences,
}) {
  return ReaderBootstrap(
    loadAyahs: ayahs,
    loadChapters: chapters ?? () async => [{'id': 1}],
    loadPagesIndex: pagesIndex ?? () async => [[[1, 1, 1]]],
    loadPreferences: preferences ?? () async => ReaderPrefs.defaults(),
  );
}

void main() {
  test('loads assets and preferences into one snapshot', () async {
    const prefs = ReaderPrefs(
      bookmarks: [7],
      ayahBookmarks: ['2:255'],
      lastOpenedPage: 42,
      activeWayIndex: 0,
      focusHintSeen: true,
      keepAwake: false,
    );
    final snapshot = await _bootstrapWith(
      ayahs: () async => [
        {'sura_no': 1, 'aya_no': 1, 'page': 1},
      ],
      preferences: () async => prefs,
    ).load();

    expect(snapshot.essentialError, isNull);
    expect(snapshot.preferencesError, isNull);
    expect(snapshot.hasEssentialData, isTrue);
    expect(snapshot.ayahs, hasLength(1));
    expect(snapshot.chapters, hasLength(1));
    expect(snapshot.pagesIndex, hasLength(1));
    expect(snapshot.pageCount, 1);
    expect(snapshot.preferences.lastOpenedPage, 42);
    expect(snapshot.preferences.bookmarks, [7]);
  });

  test('reports asset failure but still loads preferences', () async {
    final snapshot = await _bootstrapWith(
      ayahs: () async => throw StateError('missing asset'),
      preferences: () async => const ReaderPrefs(
        bookmarks: [3],
        ayahBookmarks: <String>[],
        lastOpenedPage: 9,
        activeWayIndex: 1,
        focusHintSeen: false,
        keepAwake: true,
      ),
    ).load();

    expect(snapshot.essentialError, isA<StateError>());
    expect(snapshot.preferencesError, isNull);
    expect(snapshot.hasEssentialData, isFalse);
    expect(snapshot.preferences.lastOpenedPage, 9);
  });

  test('reports preference failure and falls back to defaults', () async {
    final snapshot = await _bootstrapWith(
      ayahs: () async => const <dynamic>[],
      preferences: () async => throw StateError('no storage'),
    ).load();

    expect(snapshot.essentialError, isNull);
    expect(snapshot.preferencesError, isA<StateError>());
    expect(snapshot.preferences.lastOpenedPage, 1);
    expect(snapshot.preferences.activeWayIndex, 1);
    expect(snapshot.preferences.keepAwake, isTrue);
  });

  test('a second load recovers from a transient asset failure', () async {
    var attempts = 0;
    final bootstrap = ReaderBootstrap(
      loadAyahs: () async {
        if (attempts++ == 0) throw StateError('transient');
        return const <dynamic>[];
      },
      loadChapters: () async => const <dynamic>[],
      loadPagesIndex: () async => const <dynamic>[],
    );

    expect((await bootstrap.load()).hasEssentialData, isFalse);
    expect((await bootstrap.load()).hasEssentialData, isTrue);
  });
}
