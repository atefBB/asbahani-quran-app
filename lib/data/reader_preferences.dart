import 'package:shared_preferences/shared_preferences.dart';

/// Reader state kept between sessions.
///
/// The keys, defaults and stored shapes match the values the app has always
/// used, so moving them here does not migrate or invalidate existing installs.
class ReaderPreferences {
  ReaderPreferences._();

  static const _lastOpenedPageKey = 'lastOpenedPage';
  static const _lastTabPanelIndexKey = 'lastTabPanelIndex';
  static const _activeWayIndexKey = 'activeWayIndex';
  static const _focusHintSeenKey = 'focusHintSeen';
  static const _bookmarksKey = 'bookmarks';
  static const _ayahBookmarksKey = 'ayahBookmarks';

  static Future<int> lastOpenedPage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_lastOpenedPageKey) ?? 1;
  }

  static Future<void> setLastOpenedPage(int page) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastOpenedPageKey, page);
  }

  static Future<int> lastTabPanelIndex() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_lastTabPanelIndexKey) ?? 0;
  }

  static Future<void> setLastTabPanelIndex(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastTabPanelIndexKey, index);
  }

  static Future<int> activeWayIndex() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_activeWayIndexKey) ?? 1; // asbahani
  }

  static Future<void> setActiveWayIndex(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_activeWayIndexKey, index);
  }

  static Future<bool> focusHintSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_focusHintSeenKey) ?? false;
  }

  static Future<void> setFocusHintSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_focusHintSeenKey, true);
  }

  static Future<List<int>> bookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs
            .getStringList(_bookmarksKey)
            ?.map((entry) => int.parse(entry))
            .toList() ??
        <int>[];
  }

  static Future<void> setBookmarks(List<int> pages) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _bookmarksKey,
      pages.map((page) => page.toString()).toList(),
    );
  }

  static Future<List<String>> ayahBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_ayahBookmarksKey) ?? <String>[];
  }

  static Future<void> setAyahBookmarks(List<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_ayahBookmarksKey, keys);
  }
}
