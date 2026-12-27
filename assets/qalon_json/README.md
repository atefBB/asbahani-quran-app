# Qaloon/KFQC ayah hit layers

Vendored from [quran-ws/quran-svg](https://github.com/quran-ws/quran-svg) in
`mushafs/qalon/kfqc/json/` (`001.json` … `604.json`), together with the 604
full-page Qaloon SVGs in `mushafs/qalon/kfqc/svg/`.

- `assets/qalon/` holds the 604 compiled full-page vectors (`1.svg.vec` …
  `604.svg.vec`), built with `dart run tool/compile_qalon_svgs.dart <checkout>`
  at full precision (`useHalfPrecisionControlPoints: false`).
- `assets/qalon_json/viewboxes.json` is generated from the local SVGs' exact
  `viewBox` values; Qaloon's viewBoxes differ from Warsh's, so hit-testing and
  highlights need this separate map.
- Qaloon shares the Warsh/KFQC 604-page layout and 6,214 ayah identities, so
  `assets/quran-pages-index.json` resolves every ayah to a page containing it
  in both vector styles. Unlike Warsh, four boundary ayahs (`4:44`, `20:86`,
  `24:36`, `24:42`) have polygons on two adjacent Qaloon pages.
- Surah-cropped upstream variants are not bundled: every jump shows the full
  mushaf page.

Upstream polygon/metadata layer is CC BY 4.0 (attribution waived for product
use); tooling is MIT; Qaloon artwork was traced from KFQC `1443-qalon.zip`. See
upstream `docs/PROVENANCE.md` and `NOTICE.md` for full terms.
