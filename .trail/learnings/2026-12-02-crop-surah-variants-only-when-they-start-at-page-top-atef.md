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
  - assets/warsh_json/viewboxes.json
  - handover.md
---

## Decided
- Return a surah variant from `AyahPageGeometry.variantKeyFor` only when its
  viewBox starts at the page top (`top <= 1`). A surah that begins partway down
  the page now keeps the full mushaf page on a surah jump.
- Of the 118 variants, 54 start at the top and 64 start mid-page. Only 6 of the
  top-aligned ones are reachable by a surah-start jump (pages 587, 591,
  601–604), so most jumps keep the full page.

## Tried and ruled out
- Cropping a mid-page surah: the fitted box centers a bottom slice in a
  tall area, so the reader shows large blank bands above the page content
  (reported on page 267 → surah 16, where the crop starts at y=222.85).
- Checking whether a surah starts a page through `chapters.json` alone: not
  needed — the variant viewBox already encodes the crop, and `top <= 1` is the
  authoritative signal.

## Watch out
- Variant geometry is still used for ayah jumps on top-aligned variants; for
  mid-page surahs the base page geometry is loaded and stays aligned with the
  full-page artwork.
- Recompiling the variants keeps the same viewBox data; do not regenerate
  crop boxes without rechecking `assets/warsh_json/viewboxes.json` tops.
- Browser check: the release web build must be served after `flutter build web
  --release`; compare the surah-jump screenshot against the page-load
  screenshot for pixel identity.

In the code: variantKeyFor reads the key's viewBox from viewboxes.json and
returns it only when `viewBox.top <= 1`; test/ayah_geometry_test.dart covers
267-surah15 (top), 267-surah16 and 106-surah5 (mid-page).
