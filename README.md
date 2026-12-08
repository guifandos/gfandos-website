# Guillermo Fandos - personal website

Academic website built with [Quarto](https://quarto.org/).

## Build

```bash
quarto preview    # local preview while editing
quarto render     # writes the site to docs/
```

The rendered site goes to `docs/` (`output-dir` in `_quarto.yml`). GitHub
Pages serves it from that folder, so commit `docs/` after rendering. There is
no GitHub Actions workflow.

## Adding content

- **A paper**: copy one entry in `data/publications.yml` and edit it. Add
  `selected: true` to show it on the home page. Both the home page and
  `publications.qmd` read this file.
- **A news item**: copy one entry in `data/news.yml`. The home page shows the
  latest five.
- **A team photo**: save it as `images/people/<name>.jpg` and put
  `![](images/people/<name>.jpg){fig-alt="..."}` inside that person's
  `::: {.photo-slot}` block in `people.qmd`, replacing the TODO comment.
- **A project photo**: in `index.qmd` or `projects/index.qmd`, change the
  tile's `::: {.img .blank}` to `::: {.img}` and replace the TODO comment with
  an image line, as in the RIMed-Fauna tile.
- **Text**: edit the `.qmd` pages. Site settings, navbar and footer are in
  `_quarto.yml`; colours, type and layout classes are in `styles/lattice.scss`.

## Design notes and tools

See `design/README.md` for the design brief, the content sources and the
screenshot tools.

## Contact

Guillermo Fandos - gfandos@ucm.es
