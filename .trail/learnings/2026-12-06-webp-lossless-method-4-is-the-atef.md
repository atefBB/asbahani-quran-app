---
title: WebP lossless method 4 is the Asbahani size win; AVIF loses
author: Atef
date: 2026-12-06
branch: svg-pages
id: l-7667baa4
scope: repo
status: active
src: agent
touches:
  - handover.md
  - pubspec.lock
---

## Decided
- Convert `assets/quran_pages/` to WebP lossless, quality=100, method=4. A full 604-page trial went from 67,569,671 B PNG to 49,018,502 B WebP (72.55%), and every decoded page matched the PNG pixel-for-pixel.
- Keep method=4: method=6 saved only 250,856 B more but took about 9x longer.

## Tried and ruled out
- AVIF 4:4:4 at quality 90/85/80 measured 98.38%/89.84%/85.25% of PNG, all larger than WebP lossless and lossy. AVIF is rejected.

## Watch out
- Three pages (4, 6, 98) grow by 2,434 B total as WebP; negligible. `assets/quran_pages/`, `QuranPageImage` and the page tests still point at `.png` until the asset swap is applied.
