---
title: raw azrak SVGs live in a private artifact repo
author: Atef
date: 2026-11-30
branch: svg-pages
id: l-a88ad7a7
scope: repo
status: active
src: agent
touches:
  - tool/compile_azrak_svgs.dart
  - docs/ayah-bookmarking.md
---

## Decided
- Keep only the seven geometry-parity fixtures (pages 1, 2, 3, 15, 106, 300, 604; 2.9 MB) in `test/fixtures/azrak/`; all 604 raw SVGs (329 MB) go to the private `asbahani-azrak-raw-svgs` repo. `tool/compile_azrak_svgs.dart` takes an optional source directory to regenerate the full compiled set from that checkout.

## Tried and ruled out
- Git LFS was unavailable locally (`git-lfs not installed`) and would still download the files on checkout; history migration would need a force-push. Local-only archive would stop teammates from regenerating compiled assets. User chose a private GitHub artifact repo.
- `gh repo create` failed with "does not have the correct permissions to execute CreateRepository" for this token; the repo was created through the signed-in GitHub web session instead, then pushed over SSH.

## Watch out
- No history rewrite was done: this repo's `.git` is still ~693 MB and older clones keep the deleted blobs until a separate filter-repo/force-push decision.
- Any new parity page added to `test/ayah_geometry_test.dart` needs its raw SVG kept in `test/fixtures/azrak/` too.
