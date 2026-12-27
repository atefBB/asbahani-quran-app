# Handover

Living document for the `svg-pages` branch. Update it whenever a backlog item
starts or finishes.

## Current state

- Branch: `svg-pages`
- Latest tag: `v1.28.0-beta` (Azrak full-precision vectors); CI run
  `52094155772` succeeded
- Previous tags: `v1.27.0-beta` (`8482a3a`; CI run `48577277779` succeeded);
  `v1.26.0-beta` (`cb4c31b`; CI run `48529749336` succeeded)
- Latest shipped release APKs (`v1.28.0-beta`, all upload-key signed). Each is
  **127,188,156 bytes / 121.3 MiB larger** than `v1.27.0-beta` — the restored
  full-precision Azrak vectors (item 3 tradeoff reversed for glyph sharpness):
  - `app-release.apk` (universal): **314,222,449 bytes / 314.2 MB**
  - `app-arm64-v8a-release.apk`: **280,930,915 bytes / 280.9 MB**
  - `app-armeabi-v7a-release.apk`: **278,409,155 bytes / 278.4 MB**
  - `app-x86_64-release.apk`: **282,404,437 bytes / 282.4 MB**
- Latest code: tag `v1.28.0-beta` plus **uncommitted, untagged Qaloon work**
  (backlog item 14 below). Implemented locally and browser-verified; awaiting
  approval to commit/push/tag. New assets add ~231.8 MB raw / ~184.9 MB
  deflated, so the next release APKs will be roughly +185 MB over
  `v1.28.0-beta` (estimated universal ~500 MB, arm64 ~466 MB).
- `assets/azrak` is 262 MB (604 full pages) after recompiling full-precision
  control points from the private `asbahani-azrak-raw-svgs` sources. The earlier
  fp16 build (138 MB) softened dense ayah glyph edges; this restores the sharper
  outlines at the cost of a larger install. All 604 full-page assets decode and
  the vector/geometry/prefetch tests pass.
- `assets/quran_pages` now ships 604 lossless WebPs (49,018,502 B total,
  pixel-identical to the 67,569,671 B PNG set). `QuranPageImage`,
  `PagePrefetchController`, the page test, README and docs point at `.webp`;
  `tool/convert_asbahani_pages.py` regenerates the set.
- Playwright sweep over all **604 pages**: every page loaded its
  `NNN.svg.vec`, rendered non-blank (ink coverage 8.4–15.5%) and made **zero**
  `-surah` asset requests.
- Playwright sweep of the WebP Asbahani pages over all **604 pages**: each
  loaded its `NNN.webp`, rendered non-blank (ink coverage 17.07–49.6%, mean
  20.4%) and made **zero** `.png` requests. A Flutter test also decodes all 604
  WebPs in the engine.
- The error-state code had grown each split APK ~0.05–0.07 MB vs `v1.15.0-beta`;
  pruning the variants in `v1.25.0-beta` more than offsets that.
- CI action versions: `actions/checkout@v7`, `actions/setup-java@v6`,
  `subosito/flutter-action@v2`.
- `flutter analyze`: clean
- `flutter test`: 54/54 passing (with uncommitted Qaloon work; 51/51 at tag
  `v1.28.0-beta`)
- Raw SVG fixtures: 7 parity pages (~2.9 MB) in `test/fixtures/azrak/`; the
  full 604-page source set (plus the now-unused surah variants) remain in the
  private `asbahani-azrak-raw-svgs` repo.

The app bundles three complete mushaf styles (two shipped, one awaiting
release): 604 Asbahani WebP pages, 604 compiled Warsh `.svg.vec` full pages,
and 604 compiled Qaloon `.svg.vec` full pages. Every surah or ayah jump shows
the full mushaf page. The ayah hit layers come from vendored
`assets/warsh_json/` and `assets/qalon_json/`, not from parsing the SVGs.

## Size background

The APK jumped from 241.8 MB (`v1.9.7`, raw SVGs) to 338.9 MB (`v1.9.8`,
compiled `.vec`) even though the source assets shrank from 329 MB to 262 MB.
Reason: raw SVG text compresses ~68% inside the APK, while binary vec data
compresses only ~23%. Azrak assets alone went from 111.3 MB to 209.6 MB
deflated.

The menu change in `v1.9.9` added only ~0.36 MB.

## Backlog

Status legend: `[done]`, `[in progress]`, `[open]`, `[declined]`.

### 1. Split Android builds by ABI / publish AAB — `[done]`

The universal APK carried native libraries for three ABIs (49.0 MB total):
arm64-v8a 16.7 MB, armeabi-v7a 14.1 MB, x86_64 18.2 MB. The release workflow
now builds both `flutter build apk --release` (universal fallback) and
`flutter build apk --release --split-per-abi`, and uploads all four APKs to
each tagged release. Measured at `v1.14.0-beta`: arm64 saves 33.0 MB,
armeabi-v7a 35.6 MB, x86_64 31.6 MB vs universal — no visual risk. Publishing
an AAB for Play is still a separate, optional follow-up (GitHub releases need
the split APKs).

### 2. Remove unused bundled assets — `[done]`

- Deleted `assets/quran.db` (unused; 2.436 MB compressed in the APK).
- Removed the `arabic_font` dependency (71 files, 4.996 MB compressed) and the
  unused local `avenir` family / `avenir-regular.otf` (0.037 MB). Vendored only
  Avenir Arabic Regular into `assets/fonts/AvenirArabic/` with its MIT licence;
  the theme now uses `fontFamily: 'Avenir Arabic'` from the app bundle.
- Removed the release `INTERNET` permission from
  `android/app/src/main/AndroidManifest.xml` (debug/profile manifests keep it
  for the Flutter tool).
- Updated README references to `quran.db`, `arabic_font` and the azrak asset type.
- **Measured asset saving: 7.431 MB deflated**; the released APK dropped
  7,467,262 bytes (339,296,477 → 331,829,215) after Dex/manifest changes.
- Verified: `flutter pub get`, `flutter analyze` clean, `flutter test` 15/15, and
  a clean `flutter build bundle` contains only the vendored Avenir font — no
  `quran.db`, `avenir-regular.otf` or `arabic_font` package assets.
- CI built and published `v1.10.0-beta` successfully; the released APK was
  inspected and contains none of the three removed assets.

### 3. Half-precision compiled SVG pages — `[done]` (reversed in `v1.28.0-beta`)

The fp16 tradeoff below was shipped through `v1.27.0-beta`, then reverted in
`v1.28.0-beta`: users noticed softened ayah glyphs, so all 604 Azrak pages were
recompiled at full precision (`useHalfPrecisionControlPoints: false`). See the
2026-12-27 change log entry for the current sizes.

`useHalfPrecisionControlPoints: true` in `tool/compile_azrak_svgs.dart` cuts
azrak from 209.6 MB to ~82 MB deflated. Earlier pixel sampling projected a
~212 MB APK; the measured universal APK is 222,991,795 B (223.0 MB), a
152.0 MB / 40.5% reduction. At the time the 118 surah variants were recompiled
too; they were pruned in `v1.25.0-beta` when the reader moved to full pages
only. The user approved shipping after a browser comparison against full
precision: page 300 and the `106-surah5` variant stay legible at 1× and 3×,
with mean channel deltas under 1.4/255 (glyph-edge anti-aliasing only). All
722 assets decoded at the time; `flutter test test/vector_assets_test.dart
test/ayah_geometry_test.dart test/page_prefetch_test.dart` is 15/15.
Tessellation remains off: it renders nearly blank in browser parity checks.

### 4. Build/release reliability — `[done]`

- `[done]` Release builds now use a real upload keystore instead of
  `signingConfigs.debug`. The tag workflow decodes `KEYSTORE_BASE64` into
  `android/app/upload-keystore.jks` and writes `android/key.properties` from
  `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD`; the workflow stops with
  a named list if any secret is missing, and Gradle then signs with that key.
  Local builds without `key.properties` still use the debug key so
  `flutter run --release` works.
  **Action needed: add those four secrets in GitHub repo settings before the
  next tag build.**
- `[done]` `.github/workflows/flutter-check.yml` runs `flutter analyze` and
  `flutter test` on every pull request (and on demand), with the same Flutter
  version as the release workflow.
- `[done]` `test/vector_assets_test.dart` decodes all 604 compiled pages with
  `VectorGraphicsCodec`, asserting a complete decode, a non-zero viewBox, paths
  and draw commands. `vector_graphics_codec` is pinned as a dev dependency to
  match the transitive version used by `vector_graphics`.
- `[done]` CI action deprecations: `actions/checkout@v7` and
  `actions/setup-java@v6` now run on Node 24 in both active workflows, replacing
  the Node 20 `v4` actions that GitHub warned were deprecated. Existing inputs
  (`distribution: temurin`, `java-version: "17"`) are unchanged, so the Gradle
  8.14 / JDK 17 pin stays intact. `subosito/flutter-action@v2` is a composite
  action and was not flagged. YAML parses cleanly and both major tags exist.
  The stale `.github/workflow/main.yml` (singular directory) still references
  `v1` actions but GitHub does not execute it, so it was left untouched.
  Tag-triggered workflows use the file at the tag, so the first build using the
  new versions was `v1.17.0-beta` (CI run `46377330243` succeeded).

### 5. Runtime/UX — `[done]`

- `[done]` Prefetch now has one path per page type: `PagePrefetchController`
  uses Flutter's image cache for WebP pages and an invisible `VectorGraphic`
  decoy (outside the `PageView`) for compiled pages. Page changes notify only
  `PagePrefetchOverlay`, not `QuranPage`; the redundant `rootBundle.load()`
  and per-page `setState` are gone.
- `[done]` `AyahSearchIndex` normalizes ayah text once at load time instead of
  on every keystroke, and matches diacritics/alef variants like the menu.
- `[done]` Compiled vector pages now use the same 'فشل تحميل الصفحة' error
  placeholder as WebP pages.
- `[done]` The error overlay's retry button now really recovers
  from a failed asset load: `QuranAssets` loads JSON with `cache: false`, so a
  failed future is not kept in `rootBundle`. Verified in the browser by hiding
  `quran-pages-index.json` (404 + overlay), restoring it, tapping retry and
  seeing the reader return; added a transient-failure retry test.
- `[done]` Wakelock defaults on but can be turned off from the settings row in
  the last menu tab (`AppPreferences.keepAwake`); startup and the toggle share
  the same preference and ignore unsupported platforms.
- `[done]` Surah-specific hit layers: implemented and shipped the approved
  on-jump UX in `v1.21.0-beta` (superseded by the full-page change below).
  Jumping to a surah or bookmarked/search-result ayah on a shared azrak page
  then showed that surah's cropped `NNN-surahX.svg.vec` variant, letterboxed
  to its viewBox, with its matching `NNN-surahX.json` hit layer and highlight.
  A `صفحة كاملة` chip returned to the full page; swiping away cleared the
  variant. The 118 upstream variant SVGs were compiled into `assets/azrak/`
  (722 files / 316 MB total) and the raw sources live under `variants/` in
  the private artifact repo (commit `2af167f`). `markers.json` was unused.
  `flutter analyze` clean, `flutter test` 52/52, web release build succeeded;
  browser-verified variant load, long-press highlight and full-page return.
  Committed as `79327e7` and tagged `v1.21.0-beta`.
- `[done]` Always show the full mushaf page (`v1.25.0-beta`). Removed the variant
  state, rendering, hit-testing and `صفحة كاملة` chip; `_focusSurah` now jumps
  to the base page and highlights with base-page geometry only. Pruned all 118
  `assets/azrak/NNN-surahX.svg.vec`, 118 `assets/warsh_json/NNN-surahX.json`
  and the unused `markers.json`; `viewboxes.json` now has exactly 604 page
  keys. Updated `tool/compile_azrak_svgs.dart`, `README.md`,
  `docs/ayah-bookmarking.md`, `assets/warsh_json/README.md` and the tests.
  `flutter analyze` clean, `flutter test` 50/50 and `flutter build web
  --release` succeeds. Playwright sweep: all 604 pages loaded their
  `.svg.vec`, rendered non-blank (coverage 8.4–15.5%) and requested no
  `-surah` asset. Screenshots for 566→surah 69 and 587→surah 82 are
  pixel-identical to the full-page load; 566/68:43 and 604/112:1 differ only
  by the ayah highlight. Committed as `b79d86c` / `d2318af` / `bdcc3f7`,
  pushed, and tagged `v1.25.0-beta`; CI run `47129855579` succeeded and
  published four signed APKs, each 16.8 MB smaller than `v1.24.0-beta`.

### 6. Maintainability — `[done]` (refactor/README part)

- `[done]` `lib/screens/quran_page.dart` went from ~1187 to **747 lines**. Extracted
  `lib/data/reader_preferences.dart`, `lib/data/quran_assets.dart`,
  `lib/screens/quran_tabs.dart`, `lib/widgets/quran_page_image.dart` and
  `lib/widgets/reader_chrome.dart`; preference keys/defaults, bookmark JSON,
  page rendering, gesture handling and snackbar timing are unchanged. Added
  `quran_assets_test.dart`, `reader_preferences_test.dart` and
  `quran_tabs_test.dart`. `flutter analyze` clean, `flutter test` 39/39,
  `flutter build web --release` succeeds, and before/after screenshots of the
  home and menu are byte-identical (SHA-256 `43ae6bdd…d54` and `d502890c…825`,
  including a fresh-port check).
- `[done]` README now matches the app: two mushaf styles, four bottom-sheet
  tabs, focus mode, ayah-only long-press bookmarks, current menu navigation,
  split-APK release notes, real repo URLs and no reference to removed audio.
- `[done]` Page count is derived from the loaded page index: `ReaderSnapshot.pageCount`
  is `pagesIndex.length`, and `QuranPage.totalPagesNumber` plus
  `PagePrefetchController.totalPages` are filled from it during bootstrap. No
  literal `604` remains in `lib/`. `test/helpers/page_manifest.dart` reads the
  declared `pageCount` from `quran-pages-index.json`, and
  `test/page_count_test.dart` checks it matches `pages.length` and that every
  page has both PNG and compiled-vector assets; the asset and hit-layer tests
  now use that value instead of a literal. `flutter analyze` clean,
  `flutter test` 47/47, web release build succeeds with a clean console.
- `[done]` Async error states: `ReaderBootstrap` captures asset and preference
  load failures separately; a blocking `ReaderErrorOverlay` with retry appears
  only when essential data fails, while preference failures fall back to
  defaults and show a snackbar. `PersistenceErrorReporter` reports each failed
  save once, re-arms after a successful write, and lets bookmark import suppress
  its success message when persistence failed. Added bootstrap, overlay and
  reporter tests. `flutter analyze` clean, `flutter test` 46/46, web release
  build succeeds. Browser MCP stayed paused, so a fresh visual-hash comparison
  was not captured for this change.
- `[done]` Raw SVG fixture hygiene: all 604 raw azrak SVGs (329 MB) now live in
  the private `asbahani-azrak-raw-svgs` repo; this repo keeps only the seven
  pages used by the geometry parity tests (1, 2, 3, 15, 106, 300, 604; 2.9 MB).
  `tool/compile_azrak_svgs.dart` accepts a source directory so the full compiled
  set can still be regenerated, and the ayah-bookmarking doc records where the
  sources live. No history rewrite or Git LFS was done, so older clones still
  carry the blobs in `.git` (~693 MB).

### 7. Convert Asbahani PNGs to WebP — `[done]`

Decision: keep both mushaf styles bundled and convert the 604 Asbahani page
PNGs (`assets/quran_pages/`) to **WebP lossless**, quality 100, method 4.
**AVIF is rejected** by the measurement below. This keeps the current
fully-offline, two-mushaf install and avoids a second release matrix.

Measurement (2026-12-06, all 604 pages, Pillow 13/libwebp, 12 workers):

- PNG baseline: **67,569,671 B**.
- WebP lossless, quality 100, method 4: **49,018,502 B (72.55%)**, saving
  **18,551,169 B**; all 604 decoded images are pixel-identical to the PNGs.
- WebP lossless method 6: 48,767,646 B, only **250,856 B** smaller than method
  4 but about 9× slower; not worth the extra encoding time.
- AVIF 4:4:4 at quality 90 / 85 / 80: 98.38% / 89.84% / 85.25% of PNG. All
  were larger than WebP lossless and lossy, so AVIF is out.
- Three pages (4, 6, 98) are a combined 2,434 B larger as WebP; negligible.

Applied:

- The 604 PNGs are replaced by the 604 WebPs. `QuranPageImage`,
  `PagePrefetchController`, the page-count test, README and
  `docs/ayah-bookmarking.md` point at `.webp`.
- `tool/convert_asbahani_pages.py` regenerates the set and fails if any decoded
  page differs from its PNG source. The `assets/quran_pages/` glob in
  `pubspec.yaml` already picks up the new extension.
- APK impact measured by repacking the published arm64 `v1.25.0-beta` APK with
  the WebPs in place of the stored (uncompressed) PNGs:
  **172,226,703 B → 153,650,123 B, saving 18,576,580 B / 17.7 MiB**.
  The other APKs should shrink by the same amount; the next tag records the
  real CI output.
- Browser sweep and test results are recorded under Current state.

### 8. Bookmark repair — `[open]`

- Page bookmarks can be loaded, imported, exported and listed, but there is no
  way to create one in the app, and imported page bookmarks cannot be deleted.
  Add a page-bookmark toggle (for example long-press the page number or add a
  bookmark action to the menu) plus delete with confirmation in the bookmarks
  tab.
- Add delete for ayah bookmarks from the list; today removal requires
  long-pressing the exact ayah on a Warsh page.
- Keep the stored `page` and `surah:ayah` shapes compatible with existing
  export/import files. Labels, notes or collections can follow later.
- Add tests for create, remove, persistence and export/import round trips.

### 9. Search and ayah actions — `[done]`

- `SearchTab` is debounced at 250 ms and owns its result list, so typing does
  not rebuild the reader or rescan all 6,236 ayahs on every keystroke. It shows
  the result count, a clear action, loading/empty states and keeps the query
  text when the sheet is reopened.
- Search results and bookmarked ayahs expose bookmark, copy and share actions.
  Copy/share include the ayah text, surah:ayah, page and app attribution. The
  bookmark list can remove an ayah after confirmation.
- On the default Asbahani WebP pages, search and bookmark jumps open an ayah
  detail card with the text, surah:ayah and page, plus the same actions. On
  Warsh the existing inline highlight still appears. Long-press ayah bookmarking
  stays Warsh-only until Asbahani hit layers exist.
- Actions reuse the stored `surah:ayah` keys, so export/import stays compatible.
- Covered by `test/quran_tabs_test.dart` (debounce, count, copy/share/remove
  callbacks) and verified in a headless Chromium web build with a live search,
  detail-card jump, clipboard round trip and bookmark-list refresh.

### 10. Reading comfort and settings — `[open]`

- Add a night/dim overlay for both mushafs, remembered in preferences. The
  Asbahani WebPs have a baked white background, so this needs an overlay or
  colour filter rather than a page tint.
- Mark the active mushaf in the settings list and add an About section with the
  version, content sources, waqf notice and repository link.
- Consider left/right tap zones for page turns and a true two-page spread in
  landscape on tablets, while preserving the current swipe and focus-mode
  behaviour.

### 11. Release engineering — `[open]`

- Every APK currently reports `1.0.0` / `versionCode 1` because `pubspec.yaml`
  and CI do not derive the version from the release tag. Before any Play Store
  AAB, pass `--build-name` and a monotonically increasing `--build-number`
  derived from `vX.Y.Z[-beta]`, and verify with `aapt dump badging`.
- Add an AAB build/upload path for Play while keeping the GitHub split APKs.
- Run analyze, tests and a web build on pushes to the working branches, not
  only pull requests.
- Add a Play privacy policy, listing and data-safety checklist if publishing
  there.

### 12. Reading progress and khatmah — `[open]`

- Add a daily reading target, juz/hizb progress, completion tracking and a
  resume prompt.
- Extend backup beyond bookmarks to include last page, mushaf style and reader
  settings, with a versioned import format.
- Keep progress local-only and keep the offline guarantee.

### 13. Larger features under consideration — `[open]` (not scheduled)

- Ayah hit layers for the Asbahani pages if the source geometry can be
  generated locally.
- Accessibility (semantics, larger tap targets, contrast) and English/French
  UI; chapter metadata already has English/French names.
- Revisit a lite flavor or on-demand mushaf packs only if WebP/AVIF conversion
  does not reduce the install enough.
- `[declined]` Audio recitation, translation and tafsir are out of scope. The
  user explicitly excluded them; keep this a focused offline mushaf reader and
  do not propose them again.

### 14. Add Qaloon riwayat from `quran-ws/quran-svg` — `[in progress]` (code complete, awaiting release approval)

Requested by the user: `https://github.com/quran-ws/quran-svg`, Qaloon/KFQC
604 full pages. Full precision to match the user's sharpness requirement for
Azrak (fp16 was rejected in item 3).

- Source: sparse checkout of `mushafs/qalon/kfqc/svg` (368,022,803 B) and
  `mushafs/qalon/kfqc/json` (2,216,530 B). No raw SVGs are committed; only the
  compiled vectors and polygon JSON are bundled. Upstream attribution:
  CC BY 4.0 for the polygon/metadata layer, MIT tools, attribution waived for
  product use; Qaloon traced from KFQC `1443-qalon.zip` (`docs/PROVENANCE.md`).
- `tool/compile_qalon_svgs.dart` compiles all 604 base pages into
  `assets/qalon/1.svg.vec` … `604.svg.vec` (231,809,039 B) with
  `useHalfPrecisionControlPoints: false`, `enableOverdrawOptimizer: false` and
  PathOps initialized; copies `assets/qalon_json/001.json` … `604.json` and
  writes `assets/qalon_json/viewboxes.json`. The 118 surah-cropped variants are
  not bundled.
- Qaloon shares the Warsh/KFQC 604-page layout and all 6,214 ayah identities,
  so `assets/quran-pages-index.json` resolves every ayah to a page containing
  it in Qaloon too. Qaloon's viewBoxes differ from Warsh's (only 11/604 match),
  and four boundary ayahs (`4:44`, `20:86`, `24:36`, `24:42`) have polygons on
  two adjacent Qaloon pages; each vector style therefore has its own
  `viewboxes.json`, JSON hit layer and geometry cache key.
- `lib/data/mushaf_style.dart` defines the three styles in `activeWayIndex`
  order (0 Azrak, 1 Asbahani, 2 Qaloon). Generalized `QuranPageImage`,
  `PagePrefetchController`, `AyahPageGeometry.load(..., jsonDir:)` and
  `quran_page.dart` (ways menu, background tint, highlight, long-press,
  search/bookmark jumps). `_ayahGeometryCache` is keyed by `jsonDir:page`, and
  switching styles clears the active highlight.
- Verified: `flutter analyze` clean, `flutter test` 54/54 (all 604 Qaloon
  vectors decode; Qaloon geometry, hit layer and prefetch covered), web release
  build. Headless Chromium / browser check of style index 2: Qaloon vectors
  and `qalon_json` load, page 100 renders full ink (6.6% dark vs 5.3% for
  Azrak), long-press resolves `4:134` via Qaloon polygons and persists the
  ayah bookmark, no console errors from the app.
- Remaining: user approval to commit/push/tag; CI build to record real APK
  sizes, then update Current state with the tag and measured deltas.

## Change log

- 2026-11-24: Created this handover with the size investigation and backlog.
- 2026-11-24: Point 2 done — removed `quran.db`, the `arabic_font` package and
  unused `avenir` font, vendored Avenir Arabic Regular, dropped release
  `INTERNET` permission, updated README. Analyze clean, 15/15 tests pass.
  Tagged/pushed `v1.10.0-beta`; CI APK is 331.8 MB, 7.47 MB smaller than
  `v1.9.9-beta`, and contains none of the removed assets.
- 2026-11-24: Added bookmark export/import in the bookmark tab. Export shares a
  JSON file with both page and ayah bookmarks (`lib/data/bookmark_transfer.dart`);
  import picks a `.json` file and merges, deduplicating and keeping existing
  bookmarks. Added `share_plus` + `file_picker`, 7 transfer tests, and a
  notifier so the open bottom sheet refreshes after import. Analyze clean,
  22/22 tests and web release build pass.
- 2026-11-24: `v1.11.0-beta` CI build failed: `share_plus 12.0.2` ships Kotlin
  2.2 metadata, which the project's KGP 1.9.24 could not compile. Bumped
  `org.jetbrains.kotlin.android` to 2.2.20 in `android/settings.gradle`;
  `v1.11.1-beta` built and published successfully (332.3 MB APK). The
  `v1.11.0-beta` tag exists but has no release — use `v1.11.1-beta`.
- 2026-11-25: `v1.11.2-beta` moved the page number and RTL side marker into the
  header; `v1.12.0-beta` restored the tappable page number to the footer and
  added edge-swipe focus mode. This handover lagged behind those tags until the
  2026-11-26 pass.
- 2026-11-26: Runtime/UX pass on `svg-pages`: unified page prefetch behind
  `PagePrefetchController`/`PagePrefetchOverlay`, added a precomputed
  `AyahSearchIndex`, added a vector-page error placeholder, and made the
  wakelock a reader setting (on by default) in the last menu tab. Added
  `mounted` guards to the async loaders and refreshed the deprecated
  `Share.shareXFiles` call. `flutter analyze` clean, 29/29 tests pass.
  Tagged/pushed `v1.13.0-beta`.
- 2026-11-26: Build/release reliability: added a PR workflow for `flutter
  analyze` + `flutter test`, a `VectorGraphicsCodec` test that decodes all 604
  compiled pages, and real upload-key signing in CI through four repository
  secrets (debug key retained for local builds). `flutter analyze` clean,
  30/30 tests pass. Tagged/pushed `v1.13.1-beta` after the four CI signing
  secrets were configured.
- 2026-11-29: Point 1 done — `.github/workflows/flutter-build-apk.yml` now builds
  the universal APK plus `--split-per-abi` APKs and uploads all four to each
  tagged release. YAML and shell syntax validated locally; CI run
  `46259339301` succeeded and published four signed assets at `v1.14.0-beta`
  (universal 332.5 MB, arm64 299.5 MB, armeabi-v7a 297.0 MB, x86_64 301.0 MB).
- 2026-11-29: Point 6 refactor/README part done, committed and tagged
  `v1.15.0-beta`: `quran_page.dart` 1187 → 747 lines with pref/data,
  page-rendering, chrome and tab widgets extracted into five new files; README
  audio/five-tab docs replaced with the current four-tab, ayah-bookmark,
  focus-mode and split-APK behaviour. `flutter analyze` clean, `flutter test`
  39/39, web release build succeeds, and home/menu screenshots are
  byte-identical to the pre-refactor baseline on two ports. CI run
  `46264884443` succeeded and published four signed APKs with byte sizes
  identical to `v1.14.0-beta`.
- 2026-11-29: Async error states done, committed and tagged `v1.16.0-beta`:
  startup loading moved to `lib/data/reader_bootstrap.dart`, which keeps
  essential-asset and preference failures separate; `ReaderErrorOverlay` adds a
  retry action for fatal asset failures; `PersistenceErrorReporter` shows each
  failed save once and re-arms after success. Preference read failures now open
  the menu on the default tab and show a snackbar instead of throwing. Added
  `reader_bootstrap_test.dart`, `reader_chrome_test.dart` and
  `persistence_error_reporter_test.dart`; `flutter analyze` clean, `flutter
  test` 46/46, web release build succeeds. Visual screenshot check was skipped
  because Browser MCP remained paused. CI run `46267064384` succeeded and
  published four signed APKs (universal 332.7 MB, arm64 299.6 MB,
  armeabi-v7a 297.0 MB, x86_64 301.0 MB).
- 2026-11-29: Added the non-blocking CI Node 20 / `setup-java@v4` deprecation
  warnings to the backlog.
- 2026-11-30: CI action deprecations done, committed and tagged `v1.17.0-beta`:
  bumped `actions/checkout` to `v7` and
  `actions/setup-java` to `v6` in both active workflows, eliminating the Node 20
  forced-upgrade warning and the `setup-java@v4` deprecation. Java 17 / Temurin
  pin and Flutter version are unchanged. YAML parses cleanly. Re-running checks
  surfaced two `prefer_const_constructors` infos in
  `reader_bootstrap_test.dart`; those were fixed, and `flutter analyze` is clean
  again with `flutter test` 46/46. CI run `46377330243` succeeded with the new
  workflow and published four signed APKs byte-identical to `v1.16.0-beta`
  (universal 332.7 MB, arm64 299.6 MB, armeabi-v7a 297.0 MB, x86_64 301.0 MB);
  the Node 20 and `setup-java@v4` warnings are gone.
- 2026-11-30: Derived page count done, committed and tagged `v1.18.0-beta`:
  removed the literal `604` from `lib/`; the reader and prefetch
  controller now take their bound from the loaded page index. Restoring the
  last page waits for the rebuilt `PageView` before jumping. Added a manifest
  helper, a page-asset consistency test, and switched the full-asset tests to
  the declared count. `flutter analyze` clean, `flutter test` 47/47, web release
  build succeeds with no console errors. The web server log confirms pages 1
  and 2 load; the screenshot hash did not match the older baseline because the
  capture conditions differ, so no byte-identical visual claim is made. CI run
  `46404216954` succeeded and published four signed APKs byte-identical to
  `v1.16.0-beta` / `v1.17.0-beta` (universal 332.7 MB, arm64 299.6 MB,
  armeabi-v7a 297.0 MB, x86_64 301.0 MB).
- 2026-11-30: Browser-tested the web release build of `v1.18.0-beta`: jumping to
  page 604 works (`¾ الحزب 60`, `سورة الناس`, `604`) and pages 603/604 load.
  Hiding `quran-pages-index.json` produced the fatal-load overlay, but retry
  kept failing because `rootBundle` cached the failed future. Fixed by passing
  `cache: false` to all three `QuranAssets` JSON loads and added a transient-
  failure retry test; the browser retry then recovered (requests #99 404 →
  #102 200, reader back to `الحزب 1 / سورة الفاتحة / 1`). `flutter analyze`
  clean, `flutter test` 48/48, web release build succeeds. Committed and tagged
  `v1.19.0-beta`; CI run `46415493335` succeeded with four signed APKs
  byte-identical to the previous releases. Non-blocking console
  note: `A VideoFrame was garbage collected without being closed`, plus static-
  server 404s for `flutter.js.map` and Chrome's devtools well-known file.
- 2026-11-30: Raw SVG fixture hygiene done: created the private
  `asbahani-azrak-raw-svgs` repo and pushed all 604 raw sources there (commit
  `6cbfa49`), then removed 597 fixtures from this repo (329 MB → 2.9 MB in the
  working tree), keeping only the pages used by parity tests. Added an optional
  source-directory argument to `tool/compile_azrak_svgs.dart` and updated
  `docs/ayah-bookmarking.md`. `flutter analyze` clean, `flutter test` 48/48.
  Committed and tagged `v1.20.0-beta`; CI run `46449887628` succeeded with four
  signed APKs byte-identical to the previous releases. No history rewrite:
  existing clones still hold the old blobs in `.git`.
- 2026-12-02: Half-precision vectors done (approved after the size/visual
  review). `tool/compile_azrak_svgs.dart` now passes
  `useHalfPrecisionControlPoints: true` and all 604 pages plus 118 variants
  were recompiled from the private raw SVG repo (166 MB instead of 316 MB).
  Local release APKs with Flutter 3.44.1 are 152,003,264 B smaller than
  `v1.21.0-beta` for every ABI; browser comparisons at 1× and 3× show only
  small glyph-edge differences. Vector codec, geometry and prefetch tests
  pass. Tagged/pushed `v1.22.0-beta`; CI result recorded below once published.
- 2026-12-01: Started surah-specific hit layers (product choice: show the
  cropped variant only on a surah/ayah jump). Added 118 upstream variant SVGs
  to the private artifact repo (`variants/`, commit `2af167f`) and compiled
  them into `assets/azrak/`; the compile tool now reads that subdirectory.
  `AyahPageGeometry.variantKeyFor` selects the matching variant, the menu
  reports the surah on jump, and the reader keeps variant state with a
  `صفحة كاملة` return chip. Added variant geometry, asset and codec tests;
  `flutter analyze` clean and `flutter test` 52/52. Web release build and
  browser verification passed: `106-surah5.svg.vec` plus `106-surah5.json` load
  on the Al-Ma'idah jump, long-press at surah 5 ayah 1 shows the highlight, and
  the `صفحة كاملة` chip returns to `106.svg.vec` / `106.json` with the chip
  hidden. Committed as `79327e7`, pushed, and tagged `v1.21.0-beta`; CI run
  `46626515434` succeeded and published four signed APKs (~42 MB larger than
  `v1.20.0-beta` from the compiled variants). No history rewrite: existing
  clones still hold the old raw SVG blobs in `.git`.
- 2026-12-02: Fixed surah jumps whose surah starts partway down a page showing
  a cropped slice with large blank bands. `AyahPageGeometry.variantKeyFor`
  now returns a variant only when its viewBox starts at the page top
  (`top <= 1`), so the 64 mid-page crops keep the full mushaf page. The 54
  top-aligned crops still cropped, including 48 continuation-only slices (the
  follow-up below fixes those). Verified in the browser: page 267 → surah 16
  requests no variant and is pixel-identical to the full page, page 106 →
  surah 5 stays full, and page 604 → surah 112 still loads
  `604-surah112.svg.vec`. `flutter analyze` clean, 52/52 tests. Committed as
  `cd7ef4b`, pushed, and tagged `v1.23.0-beta`; CI run `46887942292` succeeded
  and published four signed APKs byte-identical to `v1.22.0-beta`.
- 2026-12-02: Page 566 exposed the remaining case: a surah continuing from the
  previous page can start its crop at `top == 0`, so an ayah jump still showed
  a cut page (bookmark 68:43 requested `566-surah68`). `variantKeyFor` now also
  requires the surah to start on that page (`chapters.json` `page` matches), so
  only a surah beginning at the page top crops. Audit of all 118 variants:
  **6 used** (pages 587/82, 591/86, 601/103, 602/106, 603/109, 604/112), **64
  mid-page starts** and **48 top-aligned continuations** keep the full page;
  all 114 surah jumps therefore show 6 crops and 108 full pages. Browser
  checks: bookmark 566/68:43 and 267/15:91 now load only `566.svg.vec` /
  `267.svg.vec` (full page), 566 → surah 69 is pixel-identical to the full
  page, while 604/112:1 and all six valid surah jumps still load their
  variants. `flutter analyze` clean, 52/52 tests at release; an exhaustive
  variant audit test followed (all 118 variants, 6 used, 53/53). Committed as
  `3660e79` / `c906891`, pushed, and tagged `v1.24.0-beta`; CI run
  `46914765216` succeeded and published four signed APKs byte-identical to
  `v1.23.0-beta`.
- 2026-12-03: Product decision to always show the full mushaf page. Removed
  surah-variant selection and rendering (`variantKeyFor`, `QuranPageImage`
  variant fields, `_activeVariantKey`/geometry, the `صفحة كاملة` chip and
  variant hit-testing). `_focusSurah` jumps to the base page and uses base-page
  geometry for the ayah highlight. Pruned 118 variant `.svg.vec` files, 118
  variant JSON hit layers and `markers.json`; `assets/azrak` dropped from
  166 MB to 138 MB and `viewboxes.json` from 722 to 604 keys. Updated the
  compile tool, README, docs and tests (`flutter analyze` clean, 50/50).
  Verified in the browser with a full 604-page Playwright sweep (0 failures,
  no `-surah` requests, ink coverage 8.4–15.5%) plus targeted jumps. Pushed and
  tagged `v1.25.0-beta`; CI run `47129855579` succeeded, four signed APKs
  published, 16.8 MB smaller per ABI than `v1.24.0-beta`.
- 2026-12-06: Recorded the next improvement backlog. For install size, chose
  converting the 604 Asbahani PNGs to WebP (AVIF only after decoder
  verification) instead of a lite flavor or downloadable packs; scoped the
  measurement and acceptance steps in backlog item 7. Also recorded bookmark,
  search/ayah-action, reading-comfort, release-versioning, progress and
  larger-feature follow-ups. No code or release yet.
- 2026-12-06: Product scope tightened: audio recitation, translation and tafsir
  are marked `[declined]` in backlog item 13. The app stays a focused offline
  mushaf reader.
- 2026-12-06: Item 7 measurement across all 604 pages: WebP lossless quality
  100/method 4 is 49,018,502 B vs 67,569,671 B PNG (72.55%, every pixel
  identical). Method 6 saved only 250,856 B more and was 9× slower. AVIF
  q90/q85/q80 4:4:4 was 98.38%/89.84%/85.25% of PNG, so AVIF is rejected.
  Assets and code are unchanged; actual APK delta still needs a build.
- 2026-12-06: Applied the WebP conversion. Replaced all 604 Asbahani PNGs with
  pixel-identical lossless WebPs, updated `QuranPageImage`, prefetch, tests,
  README/docs, and added `tool/convert_asbahani_pages.py`. `flutter analyze`
  clean, 51/51 tests, web release build; Playwright sweep of all 604 WebP pages
  had 0 failures, 0 `.png` requests and ink coverage 17.07–49.6%. Repacking the
  published arm64 APK with the WebPs measured 172,226,703 → 153,650,123 B
  (-18,576,580 B / 17.7 MiB). Tagged `v1.26.0-beta`; CI run `48529749336`
  succeeded. Real APK sizes: universal 186,821,017 B, arm64 153,676,939 B,
  armeabi-v7a 151,138,795 B, x86_64 155,150,461 B — every split is 18,549,764 B
  (17.7 MiB) smaller than `v1.25.0-beta`.
- 2026-12-10: Implemented backlog item 9. Search now debounces 250 ms and keeps
  its result list inside `SearchTab`; result count, clear/loading/empty states
  were added. Search results and bookmarked ayahs have bookmark/copy/share
  actions, and the bookmark list removes ayahs after confirmation. Asbahani
  jumps show an ayah detail card (text, surah:ayah, page) with the same actions;
  Warsh keeps its inline highlight. `flutter analyze` clean, 51/51 tests, web
  release build. Headless Chromium verified a live search (48 results), the
  detail card, a clipboard round trip, bookmark toggling and the refreshed
  bookmark list. Tagged `v1.27.0-beta`; CI run `48577277779` succeeded. Release
  APKs: universal 187,034,293 B, arm64 153,742,759 B, armeabi-v7a 151,220,999 B,
  x86_64 155,216,281 B (65–213 KB over `v1.26.0-beta`).
- 2026-12-27: Fixed softened Azrak ayah glyphs caused by the fp16 vector build.
  Recompiled all 604 Azrak `.svg.vec` pages from the private raw SVGs with
  `useHalfPrecisionControlPoints: false` in `tool/compile_azrak_svgs.dart`.
  Asset bytes: 142,563,003 B -> 272,751,699 B (+130,188,696 B); `assets/azrak`
  138 MB -> 262 MB. `flutter analyze` clean, 51/51 tests. Tagged
  `v1.28.0-beta`; CI run `52094155772` succeeded. Real APK sizes: universal
  314,222,449 B, arm64 280,930,915 B, armeabi-v7a 278,409,155 B, x86_64
  282,404,437 B — each 127,188,156 B (121.3 MiB) larger than `v1.27.0-beta`.
- 2026-12-27: Implemented backlog item 14 (Qaloon riwayat) from
  `quran-ws/quran-svg` at full precision, with 604 compiled `.svg.vec` pages
  (231,809,039 B), 604 Qaloon ayah JSON layers + `viewboxes.json`, and the
  three-style `MushafStyle` abstraction across rendering, prefetch, geometry,
  long-press and search/bookmark navigation. `flutter analyze` clean, 54/54
  tests, web release build and headless browser verification (vector ink,
  `qalon_json` hit-testing, ayah bookmark `4:134` on page 100). Assets are
  ~184.9 MB deflated; awaiting approval to commit/push/tag and record CI APK
  sizes.
