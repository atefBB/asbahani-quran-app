import 'package:asbahani/data/reader_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('reader position and menu preferences round-trip', () async {
    expect(await ReaderPreferences.lastOpenedPage(), 1);
    expect(await ReaderPreferences.lastTabPanelIndex(), 0);
    expect(await ReaderPreferences.activeWayIndex(), 1);
    expect(await ReaderPreferences.focusHintSeen(), isFalse);

    await ReaderPreferences.setLastOpenedPage(300);
    await ReaderPreferences.setLastTabPanelIndex(2);
    await ReaderPreferences.setActiveWayIndex(0);
    await ReaderPreferences.setFocusHintSeen();

    expect(await ReaderPreferences.lastOpenedPage(), 300);
    expect(await ReaderPreferences.lastTabPanelIndex(), 2);
    expect(await ReaderPreferences.activeWayIndex(), 0);
    expect(await ReaderPreferences.focusHintSeen(), isTrue);
  });

  test('bookmark lists keep their stored shape', () async {
    await ReaderPreferences.setBookmarks([7, 300]);
    await ReaderPreferences.setAyahBookmarks(['2:255']);

    expect(await ReaderPreferences.bookmarks(), [7, 300]);
    expect(await ReaderPreferences.ayahBookmarks(), ['2:255']);
  });
}
