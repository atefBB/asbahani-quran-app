---
title: Always show the full mushaf page and drop surah-cropped variants
author: Atef
date: 2026-12-03
branch: svg-pages
id: l-3d9b71c4
scope: repo
status: active
src: agent
touches:
  - lib/screens/quran_page.dart
  - lib/widgets/quran_page_image.dart
  - lib/data/ayah_geometry.dart
  - lib/screens/quran_menu_tab.dart
  - docs/ayah-bookmarking.md
  - tool/compile_azrak_svgs.dart
  - test/ayah_geometry_test.dart
  - test/vector_assets_test.dart
  - handover.md
---

## Decided
- Every surah or ayah jump shows the **full** mushaf page. Cropping a surah's
  slice hides the rest of the page and repeatedly produced cut/blank-band bugs
  (mid-page starts, then top-aligned continuations on pages 566/587/etc.).
- Delete the variant machinery instead of gating it: remove
  `AyahPageGeometry.variantKeyFor`, `QuranPageImage.variantKey`/
  `variantViewBox`, `_activeVariantKey`/`_activeVariantGeometry`,
  `_variantKeyForPage`, `_showFullPage`, the `صفحة كاملة` chip and the
  variant hit-test branch.
- `_focusSurah(page, surah, ayah: ...)` loads only base-page geometry for the
  highlight and always jumps to `page - 1`.
- Prune all 118 `assets/azrak/NNN-surahX.svg.vec`, all 118
  `assets/warsh_json/NNN-surahX.json`, unused `markers.json`, and every
  `NNN-surahX` key in `viewboxes.json` (722 -> 604 keys). The private artifact
  repo still holds the raw variants.
- `tool/compile_azrak_svgs.dart` now compiles only `.svg` files in the source
  root, not the `variants/` subdirectory.

## Tried and ruled out
- Gating crops by `viewBox.top <= 1` (v1.23.0-beta): fixed page 267 but not
  page 566.
- Also requiring the surah to start on the page (v1.24.0-beta): left 6 crops
  and still hid the rest of the page. The product choice is full page always.
- Keeping variant assets but unused: 28 MB of dead weight in `assets/azrak`
  and a duplicate hit layer per shared page.

## Watch out
- With variants gone the base-page JSON and `.svg.vec` are the only hit/render
  pair; do not reintroduce a cropped atlas without also fixing the hit layer.
- `viewboxes.json` is now `{ "001": [...], ..., "604": [...] }` only; tests
  assert 604 keys and that no `-surah` assets remain.
- The full-page sweep scripts live outside the repo in `/var/tmp/opencode/`
  (`sweep_pages.py`). They reload each page with
  `flutter.lastOpenedPage` in localStorage, wait for `NNN.svg.vec`, crop to the
  artwork area and require >=0.5% non-background ink; observed coverage was
  8.4–15.5% for all 604 pages.
- A `flutter build web --release` can copy an empty `build/web/assets/assets`
  if assets are still being written; re-run the build if `.svg.vec` 404s.

In the code: `lib/screens/quran_page.dart` `_focusSurah` and
`_handleAyahLongPress`; `lib/widgets/quran_page_image.dart` now takes only
`page`/`azrak`/`highlight`/`onAyahLongPress`.
