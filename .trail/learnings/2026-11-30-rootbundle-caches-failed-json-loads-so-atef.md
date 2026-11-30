---
title: "rootBundle caches failed JSON loads so retry can't recover"
author: Atef
date: 2026-11-30
branch: svg-pages
id: l-496264ee
scope: repo
status: active
src: agent
touches:
  - lib/data/quran_assets.dart
  - test/reader_bootstrap_test.dart
---

## Decided
- Load the three shared JSON assets with `rootBundle.loadString(..., cache: false)` so the error overlay's retry button performs a real fetch.

## Tried and ruled out
- Browser test on the release web build: hiding `build/web/assets/assets/quran-pages-index.json` showed the fatal-load overlay, but tapping `إعادة المحاولة` kept it there. Request log had only the initial 404 — retry issued no new request because a failed `rootBundle.loadString` future stays in the bundle cache. The click itself was fine (native semantics-button click dispatched); caching was the cause.
- With `cache: false`, repeating the same test recovered: #99 404 while hidden, then #102 200 after restore, reader back to `الحزب 1 / سورة الفاتحة / 1`.

## Watch out
- Any new fatal-asset loader added under `QuranAssets` must also use `cache: false`, or retry will silently fail again.
- Preference failures are non-fatal and fall back with a snackbar; only essential assets need this treatment.
