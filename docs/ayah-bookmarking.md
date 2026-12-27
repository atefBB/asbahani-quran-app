# آيات الأزرق — وضع إشارة آية بالضغط المطوّل

Long-press an ayah on a vector mushaf page (Warsh via Al-Azraq, or Qaloon) to
bookmark that specific ayah, and manage those ayah bookmarks from the bookmarks
tab in the bottom sheet menu.

## Where the hit layer comes from

The raw azrak sources are full vector renderings of the Warsh/KFQC mushaf page.
Transparent `<path class="ayahPolygon" ...>` elements at the start of each SVG
define the clickable area of every ayah; the glyphs are rendered on top of them.
The app bundles compiled `assets/azrak/*.svg.vec` files generated from those
sources. This repo keeps only seven parity fixtures in `test/fixtures/azrak/`
(pages 1, 2, 3, 15, 106, 300 and 604); the full 604-page source set lives in
the private `asbahani-azrak-raw-svgs` repo. To regenerate every compiled page,
clone that repo and run `dart run tool/compile_azrak_svgs.dart <checkout-path>`
from the app root.

The same polygons are also published as compact per-page JSON by
[quran-svg-with-aya-clickable-layer](https://github.com/AhmedAbuelenin/quran-svg-with-aya-clickable-layer),
in `mushafs/warsh/kfqc/json/`. We vendor that JSON in `assets/warsh_json/` and
use it as the source of truth for hit-testing. Parsing a 1–3 KB JSON file is
much cheaper than regex-parsing a 300–600 KB SVG.

Qaloon uses the same 604-page KFQC layout and ayah numbering, with its own
artwork and polygon coordinates vendored in `assets/qalon/` and
`assets/qalon_json/` from
[quran-ws/quran-svg](https://github.com/quran-ws/quran-svg)
(`mushafs/qalon/kfqc/`). `tool/compile_qalon_svgs.dart` regenerates both. Each
vector style has its own `viewboxes.json`; `AyahPageGeometry.load(page,
jsonDir:)` and `_ayahGeometryCache` are keyed by style so hit-testing and
highlights use the matching polygons and viewBox.

Pinned upstream commit: `0198423eb867ba26051aba6ac902cd5d10aadd1b`
("Fix ayah identity and complete polygon coverage in per-page data"). Earlier
commits have `surahNumber: 0, ayahNumber: 0` in most page JSON files — do not
downgrade below this commit.

### Compiled display assets

`tool/compile_azrak_svgs.dart` rebuilds `assets/azrak/*.svg.vec` from the raw
fixtures. Keep `enableOverdrawOptimizer: false`: the optimizer crashes on these
pages with `Infinity or NaN toInt`. Do not initialize the tessellator either —
it produces much smaller files but renders page 300 almost blank in the
browser. The verified non-tessellated full-page output was 262 MB versus 329 MB
of raw SVG, and was pixel-identical to the raw SVG for page 300.

The upstream artifact repo also holds `NNN-surahX.svg` variants, but the app
no longer bundles or uses them: every surah or ayah jump shows the full mushaf
page. `assets/azrak/` therefore contains exactly 604 compiled `.svg.vec`
files, and `assets/warsh_json/viewboxes.json` contains exactly 604 page keys
(the 118 variant keys and their `.vec`/JSON assets have been pruned).

The raw SVGs live under `test/fixtures/` so they remain available for parity
tests without being bundled into the app. `lib/widgets/quran_page_image.dart`
renders the compiled assets through `vector_graphics`' `AssetBytesLoader` and
`createCompatVectorGraphic`.

The polygons themselves are CC0; the KFQC page artwork is free for digital
use. See upstream `NOTICE.md` for full terms.

### JSON structure

```json
[
  {
    "surahNumber": 2,
    "ayahNumber": 5,
    "x": 258.69,
    "y": 65.39,
    "polygon": "M 0.0 5.75 L 345.0 5.75 L 345.0 44.57 L 0.0 44.57 Z ..."
  }
]
```

`polygon` uses two encodings upstream: `M/L/Z` paths on most pages, and bare
`x,y x,y ...` point lists on pages 1 and 2. `AyahPageGeometry.parsePolygon`
handles both. `x`/`y` are medallion centres (currently unused for hit-testing).

### ViewBox mapping

The JSON polygons use the SVG's native coordinate space, so screen mapping
still needs the page's `viewBox`. Instead of reading it from the full SVG, we
store the exact values of the local SVGs in `assets/warsh_json/viewboxes.json`
(`{ "001": [left, top, width, height], ... }`). This preserves the small
per-page re-centering already applied to the raw SVGs in
`test/fixtures/azrak/` and their compiled `.svg.vec` outputs.

With `BoxFit.fill` in a box of size `(w, h)` and viewBox `(vx, vy, vw, vh)`:

```
svgX = vx + localDx / (w / vw)
svgY = vy + localDy / (h / vh)
```

`AyahPageGeometry.findAt(svgX, svgY)` then runs a ray-casting point-in-polygon
test over every subpath of every ayah on the page.

## Files

- `lib/data/ayah_geometry.dart`
  - `AyahPageGeometry.load(page, jsonDir: ...)` / `loadKey(key, jsonDir: ...)` —
    load JSON + viewBox for the selected vector mushaf.
  - `AyahPageGeometry.fromJson(...)` — build `AyahGeometry` objects.
  - `AyahPageGeometry.parse(svg)` — legacy SVG parser, kept for parity tests.
  - `AyahPageGeometry.parsePolygon(...)` — handles both upstream encodings.
  - `AyahGeometry.contains` / `findAt` — point-in-polygon hit-testing.
  - `pathFor` / `AyahHighlightPainter` — screen-space highlight overlay.
- `lib/widgets/quran_page_image.dart`
  - `QuranPageImage` renders the compiled full page through `vector_graphics`
    and wraps it with a `GestureDetector` that fires `onLongPressStart` (only
    for vector pages; WebP asbahani pages skip the handler because they carry
    no matching polygons).
  - `_vectorPicture(...)` loads the compiled `.svg.vec` asset and draws the
    optional `AyahHighlightPainter` overlay.
- `lib/screens/quran_page.dart`
  - `_handleAyahLongPress(page, localPosition, size)` — maps the position with
    the base-page viewBox and toggles the bookmark.
  - `_toggleAyahBookmark(surah, ayah)` — persists and shows a snack bar.
  - `BookmarksTab` — lists page bookmarks and ayah bookmarks.
  - `_focusSurah(page, surah, ayah: ...)` — jumps to the full page and sets the
    highlight using the base-page geometry.

## Storage

Ayah bookmarks use a separate SharedPreferences key:

| Key            | Value                                        | Owner                |
|----------------|----------------------------------------------|----------------------|
| `bookmarks`    | `List<String>` of page numbers               | existing page feature|
| `ayahBookmarks`| `List<String>` of `"surah:ayah"` (e.g. `2:24`)| this feature        |

`_loadBookmarks()` restores them and `_pageOfAyah(surah, ayah)` resolves the
page via `assets/quran-pages-index.json`, falling back to `assets/quran.json`.

## Geometry caching

Parsed geometry is cached in `_ayahGeometryCache` (a
`Map<String, AyahPageGeometry>` keyed by `jsonDir:page`) in `quran_page.dart`,
and the viewBox maps are cached per `jsonDir` in `AyahPageGeometry`.
`_prefetchNeighbors` also warms the JSON hit layer for neighbouring pages.
Both caches are per-session only.

## UX

- Long-press anywhere on a Warsh or Qaloon page: if the point falls inside an ayah
  polygon, the ayah reference is saved (or removed if already saved), a snack
  bar confirms the action, and the ayah is highlighted.
- Short taps still open the menu; tap vs. long-press do not conflict.
- Long-press on spaces with no ayah polygon does nothing.
- In the asbahani way there are no matching polygons, so long-press is a no-op.
- Switching mushaf clears the active ayah highlight because each style has its
  own polygon geometry.
- Jumping to a surah or bookmarked/search-result ayah always shows the full
  mushaf page. The base-page hit layer keeps the ayah highlight aligned; no
  cropped variant, letterboxing or `صفحة كاملة` chip is involved. Juz/hizb and
  plain page jumps also keep the full page.

## Tests

`test/ayah_geometry_test.dart` verifies that the vendored JSON produces the
same ayah identities, polygons and viewBox as the raw SVGs in
`test/fixtures/azrak/` on pages 1, 2, 3, 15, 106, 300 and 604, checks that the
Qaloon hit layer loads with its own viewBoxes, and covers hit-testing and
highlight mapping.
`test/page_count_test.dart` checks that all 604 display and hit-layer files
exist for every bundled style. `test/vector_assets_test.dart` decodes every
compiled Azrak and Qaloon full-page asset through the vector graphics codec.

## Future work

- Add Hafs/KFQC polygons if verse taps are wanted on the Asbahani WebP pages.
