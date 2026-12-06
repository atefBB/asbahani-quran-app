---
title: "Shrink install by converting Asbahani PNGs to WebP, not a lite flavor"
author: Atef
date: 2026-12-06
branch: svg-pages
id: l-664c001f
scope: repo
status: active
src: agent
touches:
  - handover.md
  - pubspec.lock
---

## Decided
- Keep both mushaf styles bundled and shrink the 604 Asbahani pages in `assets/quran_pages/` by converting PNG to WebP; consider AVIF only after verifying decoding on Android, iOS and Flutter web through `QuranPageImage`.
- This keeps the current fully-offline two-mushaf install and avoids a second lite/downloadable-pack release matrix. Measure pages 1, 300 and 604 plus the APK delta before converting all pages.

## Tried and ruled out
- A lite flavor or downloadable page packs: rejected for now because it adds a second release matrix and weakens the offline guarantee; revisit only if WebP/AVIF does not shrink the APK enough.

## Watch out
- `assets/quran_pages/` is 66 MB and the arm64 APK is 164.2 MB. AVIF is not guaranteed on every Flutter/OS target, so WebP is the primary format; lossy quality must keep glyph edges clean.
