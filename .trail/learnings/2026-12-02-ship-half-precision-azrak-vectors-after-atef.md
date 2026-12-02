---
title: Ship half-precision azrak vectors after measured 152 MB APK saving
author: Atef
date: 2026-12-02
branch: svg-pages
id: l-6d07ef01
scope: repo
status: active
src: agent
touches:
  - assets/azrak/1.svg.vec
  - assets/azrak/10.svg.vec
  - assets/azrak/100.svg.vec
  - assets/azrak/101.svg.vec
  - assets/azrak/102.svg.vec
  - assets/azrak/103.svg.vec
  - assets/azrak/104.svg.vec
  - assets/azrak/105.svg.vec
  - assets/azrak/106-surah4.svg.vec
  - assets/azrak/106-surah5.svg.vec
---

## Decided
- Compile all 604 full pages and 118 surah variants with half-precision control points. Every split APK is 152,003,264 B smaller than v1.21.0-beta (universal 222,991,795 B); the asset directory drops from 316 MB to 166 MB.
- Approved after comparing the same app build with full vs half assets in the browser: page 300 and the 106-surah5 variant stay legible at 1x and 3x, with mean channel deltas under 1.4/255 and differences confined to glyph edges.

## Tried and ruled out
- Keeping full precision: visually exact but ~152 MB larger download; the user chose the measured saving.
- Tessellation (~77 MB raw): renders nearly blank in browser parity checks, so it stays disabled.

## Watch out
- The older "13.3% of pixels differ" figure compares a compiled build to raw SVG; compare full vs half assets built with the same app code instead.
- Regenerating assets requires the raw sources from the private asbahani-azrak-raw-svgs repo; raw SVGs and Git history are unchanged.

In the code: tool/compile_azrak_svgs.dart passes useHalfPrecisionControlPoints: true to encodeSvg; outputs are the 722 *.svg.vec files in assets/azrak/.
