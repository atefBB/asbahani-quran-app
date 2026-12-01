---
title: Surah variants need fitted-box hit mapping and sibling chip
author: Atef
date: 2026-12-01
branch: svg-pages
id: l-a06b927d
scope: repo
status: active
src: agent
touches:
  - lib/screens/quran_page.dart
  - lib/widgets/quran_page_image.dart
  - lib/data/ayah_geometry.dart
  - lib/screens/quran_menu_tab.dart
  - tool/compile_azrak_svgs.dart
  - handover.md
---

## Decided
- Users approved surah-cropped variants only on a surah/ayah jump, with a `صفحة كاملة` chip to return to the full page and swipe-away to clear.
- The chip must be a sibling of the page `SafeArea` in the page Stack, not inside the page GestureDetector, because the outer short-tap gesture opens the bottom-sheet menu and swallows the chip tap.
- Long-press on a cropped variant must hit-test with the variant geometry and the fitted box size (`variantWidth`/`variantHeight`), not the full LayoutBuilder area. Debug mapping showed outer size (420x771) produced y=38 in the wrong crop; fitted size (420x428) with `106-surah5.json` found 5:1.
- Browser static server needs the release build (`flutter build web --release`), since local web debug has a MIME error.

## Tried and ruled out
- Keeping the chip inside `QuranPageImage`: tapping it opened the surah menu instead of returning to the full page.
- Using the full-page geometry for cropped-variant long-press: hit=null or wrong ayah because polygons are in the variant viewBox.
- Mapping variant polygons onto the bundled full page: ruled out earlier and still wrong; the app now switches both artwork and hit layer together.

## Watch out
- The private artifact repo holds 118 raw variants under `variants/` (commit `2af167f`); the compile tool reads that subdirectory and produces 722 `.svg.vec` files total.
- This item is implemented and verified but uncommitted; the user decides how to ship it.
