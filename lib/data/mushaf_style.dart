/// The bundled mushaf styles, in the order shown in the "طرق القراءة" menu.
///
/// Declaration order matches the indices persisted in
/// `ReaderPreferences.activeWayIndex`, so existing installs keep their
/// selected mushaf. Both vector styles share the
/// same 604-page KFQC layout and ayah numbering (`assets/quran-pages-index.json`),
/// but have separate artwork, polygons and viewBoxes.
enum MushafStyle {
  azrak('assets/azrak', 'assets/warsh_json'),
  asbahani(null, null),
  qalon('assets/qalon', 'assets/qalon_json');

  const MushafStyle(this.vectorDir, this.ayahJsonDir);

  final String? vectorDir;
  final String? ayahJsonDir;

  bool get isVector => vectorDir != null;

  static MushafStyle fromIndex(int index) {
    if (index >= 0 && index < values.length) return values[index];
    return asbahani;
  }

  String vectorAsset(int page) => '${vectorDir!}/$page.svg.vec';

  String ayahJsonAsset(String paddedPage) => '$ayahJsonDir/$paddedPage.json';
}
