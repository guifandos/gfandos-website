# Design folder

What is here after the clean-up of `BRIEF.md` section 12 (7 December 2026):

| Path | What it is |
|---|---|
| `BRIEF.md` | The design brief. Section 12 is the current one and supersedes earlier sections where they conflict. |
| `sources/author-texts.md` | The author's own words (ORCID biography, old research pages). Pages may trim these and fix typos, nothing more. |
| `sources/public-records.md` | Verified facts from ORCID and Zenodo: peer review, societies, funding, code and data. |
| `tools/snap.sh` | Renders the site to `_preview/` and screenshots every page at 1440 and 390 px. |
| `tools/derive-images.sh` | Makes downscaled WebP copies of photographs in `images/derived/`. |
| `tools/crop-image.sh` | Crops and resizes one photograph to WebP. |

Publications and news are not written in the pages. They live in
`data/publications.yml` and `data/news.yml` and reach the home page and
`publications.qmd` through Quarto listings rendered by the EJS templates in
`_templates/`. To add a paper or a news item, copy one YAML entry.

## Removed, and where to find it

The earlier design previews (`preview-*.html`), the canvas figure system
(`_figures.js`, `tools/export-figures.sh`), the Lattice preview template and
its builder (`_tpl_lattice.html`, `build.py`), `commons-candidates.json`, and
the schematic figures in `images/figures/` were deleted in the section 12
pass. They are all in git history: check out commit `351453a` to see them,
for example `git show 351453a:design/preview-home-E-projects.html`.

## Tools: requirements

All three tools need headless Chromium and Playwright:

- `snap.sh` drives Chromium through the Node Playwright package. It expects
  the global install under `/opt/node22/lib/node_modules` (override with
  `NODE_PATH`) and the browsers under `/opt/pw-browsers` (override with
  `PLAYWRIGHT_BROWSERS_PATH`). It also needs Quarto.
- `derive-images.sh` and `crop-image.sh` call the Chromium binary from the
  same Playwright browser install directly (`/opt/pw-browsers/chromium`, or
  the first `chromium-*/chrome-linux*/chrome` found there; override with
  `CHROME=/path/to/chrome`). They resize on a canvas because the environment
  has no PIL or ImageMagick.

Originals under `images/` are never modified; derived copies go to
`images/derived/`.

## Screenshots

`tools/snap.sh <outdir>` renders to `_preview/` (never to `docs/`) and shoots
the pages listed in its `PAGES` array at 1440 and 390 px, one load per page,
full-page, after fonts and images settle. It fails if the web fonts do not
load, if a page scrolls horizontally, or if the footer does not end at the
bottom of the document. `design/snaps/` is git-ignored.
