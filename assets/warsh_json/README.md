# Warsh/KFQC ayah hit layers

Vendored from
`https://github.com/AhmedAbuelenin/quran-svg-with-aya-clickable-layer/tree/main/mushafs/warsh/kfqc/json`
at pinned commit `0198423eb867ba26051aba6ac902cd5d10aadd1b`.

That commit is important: older revisions have `surahNumber: 0` / `ayahNumber: 0`
in most per-page JSON files.

- `001.json` … `604.json` — ayah polygons for the 604 base pages.
- `surah.json` — upstream surah index (not yet used).
- `viewboxes.json` — generated locally from `assets/azrak/*.svg`; keeps the
  exact viewBox each full page is rendered with.

Surah-specific `NNN-surahX.json` variants and `markers.json` were removed: every
surah or ayah jump now shows the full mushaf page.

Polygon/metadata contribution is CC0 1.0 upstream; KFQC page artwork is free
for digital use. See upstream `NOTICE.md` for full terms.
