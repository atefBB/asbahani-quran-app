---
title: assets/azrak compiled vec assets inflate APK size
author: Atef
date: 2026-11-24
branch: svg-pages
id: l-990b1284
scope: repo
status: active
src: agent
touches:
  - tool/compile_azrak_svgs.dart
---

## Decided
- Judge bundled asset cost by APK deflated size, not by source-file size.

## Tried and ruled out
- v1.9.7 raw SVG APK: 241.8 MB; azrak entries 343.1 MB raw / 111.3 MB deflated.
- v1.9.8 compiled `.svg.vec` APK: 338.9 MB; azrak entries 272.8 MB raw / 209.6 MB deflated. Binary vec compresses far worse than SVG text, so the APK grew ~97 MB even though source files shrank from 329 MB to 262 MB.
- v1.9.9 menu change added only ~0.36 MB; the size jump is from v1.9.8.

## Watch out
- `tool/compile_azrak_svgs.dart` can pass `--use-half-precision-control-points` (encodeSvg `useHalfPrecisionControlPoints: true`) to cut azrak to 142.6 MB raw / 82.4 MB deflated (projected APK ~212 MB). Page 300 then differs from raw SVG in 13.3% of pixels, but mean channel delta is only 1.5/255 and only 20 pixels exceed 100; content is intact.
- Tessellation is much smaller (~77 MB raw) but renders nearly blank in the browser parity check; keep it disabled.
