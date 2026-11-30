import 'package:asbahani/data/app_preferences.dart';
import 'package:asbahani/data/quran_assets.dart';
import 'package:asbahani/data/reader_preferences.dart';

/// Reader settings and saved positions loaded alongside the Quran assets.
class ReaderPrefs {
  const ReaderPrefs({
    required this.bookmarks,
    required this.ayahBookmarks,
    required this.lastOpenedPage,
    required this.activeWayIndex,
    required this.focusHintSeen,
    required this.keepAwake,
  });

  factory ReaderPrefs.defaults() => const ReaderPrefs(
        bookmarks: <int>[],
        ayahBookmarks: <String>[],
        lastOpenedPage: 1,
        activeWayIndex: 1,
        focusHintSeen: false,
        keepAwake: true,
      );

  final List<int> bookmarks;
  final List<String> ayahBookmarks;
  final int lastOpenedPage;
  final int activeWayIndex;
  final bool focusHintSeen;
  final bool keepAwake;
}

/// One startup snapshot. Essential asset failures and preference failures are
/// reported separately so a bad preference value does not hide the mushaf.
class ReaderSnapshot {
  const ReaderSnapshot({
    required this.ayahs,
    required this.chapters,
    required this.pagesIndex,
    required this.preferences,
    this.essentialError,
    this.preferencesError,
  });

  final List<dynamic> ayahs;
  final List chapters;
  final List pagesIndex;
  final ReaderPrefs preferences;
  final Object? essentialError;
  final Object? preferencesError;

  bool get hasEssentialData => essentialError == null;

  /// The reader's page count comes from the loaded page index, never a literal.
  int get pageCount => pagesIndex.length;
}

Future<ReaderPrefs> _loadPreferences() async {
  final results = await Future.wait<dynamic>([
    ReaderPreferences.bookmarks(),
    ReaderPreferences.ayahBookmarks(),
    ReaderPreferences.lastOpenedPage(),
    ReaderPreferences.activeWayIndex(),
    ReaderPreferences.focusHintSeen(),
    AppPreferences.keepAwake(),
  ]);

  return ReaderPrefs(
    bookmarks: results[0] as List<int>,
    ayahBookmarks: results[1] as List<String>,
    lastOpenedPage: results[2] as int,
    activeWayIndex: results[3] as int,
    focusHintSeen: results[4] as bool,
    keepAwake: results[5] as bool,
  );
}

/// Loads everything the reader needs at startup, capturing failures instead of
/// letting them surface as unhandled async exceptions.
class ReaderBootstrap {
  const ReaderBootstrap({
    this.loadAyahs = QuranAssets.ayahs,
    this.loadChapters = QuranAssets.chapters,
    this.loadPagesIndex = QuranAssets.pagesIndex,
    this.loadPreferences = _loadPreferences,
  });

  final Future<List<dynamic>> Function() loadAyahs;
  final Future<List<dynamic>> Function() loadChapters;
  final Future<List> Function() loadPagesIndex;
  final Future<ReaderPrefs> Function() loadPreferences;

  Future<ReaderSnapshot> load() async {
    var ayahs = const <dynamic>[];
    var chapters = const <dynamic>[];
    var pagesIndex = const <dynamic>[];
    Object? essentialError;

    try {
      final results = await Future.wait<dynamic>([
        loadAyahs(),
        loadChapters(),
        loadPagesIndex(),
      ]);
      ayahs = results[0] as List<dynamic>;
      chapters = results[1] as List<dynamic>;
      pagesIndex = results[2] as List;
    } catch (error) {
      essentialError = error;
    }

    var preferences = ReaderPrefs.defaults();
    Object? preferencesError;
    try {
      preferences = await loadPreferences();
    } catch (error) {
      preferencesError = error;
    }

    return ReaderSnapshot(
      ayahs: ayahs,
      chapters: chapters,
      pagesIndex: pagesIndex,
      preferences: preferences,
      essentialError: essentialError,
      preferencesError: preferencesError,
    );
  }
}
