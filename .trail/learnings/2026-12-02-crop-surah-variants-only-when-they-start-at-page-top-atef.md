---
title: Crop surah variants only when the surah starts at the page top
author: Atef
date: 2026-12-02
branch: svg-pages
id: l-7c1e4a92
scope: repo
status: active
src: agent
touches:
  - lib/data/ayah_geometry.dart
  - lib/screens/quran_page.dart
  - test/ayah_geometry_test.dart
  - assets/chapters.json
  - assets/warsh_json/viewboxes.json
  - handover.md
---

## Decided
- Return a surah variant from `AyahPageGeometry.variantKeyFor` only when the
  surah starts on that page (`chapters.json` `page` matches) **and** the
  variant viewBox starts at the page top (`top <= 1`).
- Checking only `top <= 1` is not enough: 48 variants are top-aligned slices
  for a surah continuing from the previous page (for example `566-surah68`
  starts at 68:43). Using one cuts the page and leaves blank bands, which an
  ayah jump or bookmark exposes even when the surah-menu jump is fixed.
- Of the 118 variants, only 6 are used (pages 587/82, 591/86, 601/103,
  602/106, 603/109, 604/112); 64 mid-page starts and 48 continuations keep the
  full page. All 114 surah jumps therefore show 108 full pages.

## Tried and ruled out
- Gating on `top <= 1` alone (shipped in `v1.23.0-beta`): fixed page 267 but
  page 566 still cropped on bookmark/ayah jumps into surah 68.
- Checking only `chapters.json` page without the viewBox top: mid-page surah
  starts (surah 69 on page 566) would still show a cut page.
- Parsing the variant JSON to find the first ayah: every variant on a page
  shares the same full-page ayah list, so the JSON cannot distinguish crops.

## Watch out
- `chapters.json` pages match `quran-pages-index.json` start pages for all 114
  surahs; regenerate both together if the page data changes.
- Variant geometry is still used for ayah jumps on the six valid crops; for
  everything else the base page geometry is loaded and stays aligned with the
  full-page artwork.
- Browser check: serve a `flutter build web --release`; compare the
  ayah/surah-jump screenshot against the page-load screenshot. Full-page jumps
  differ only by the ayah highlight overlay, surah jumps are pixel-identical.
- A build served before assets finish copying can 404 everything; re-run
  `flutter build web --release` if `build/web/assets/assets` is empty.

In the code: variantKeyFor checks the viewBox top and then
`QuranAssets.chapters()` for `chapter['page'] == page`;
test/ayah_geometry_test.dart covers 587-surah82 (used), 267-surah16 and
566-surah69 (mid-page), and 566-surah68 / 267-surah15 / 106-surah4
(top-aligned continuations).
