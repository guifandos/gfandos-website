# Notes moved out of the .qmd sources

HTML comments in a `.qmd` file are copied into the published HTML, and this
repository is public, so the notes that used to sit in the page sources live
here instead (moved 9 December 2026). Each note is listed under its file, with
the line of the page it sat above so it can be found again. The text is as it
was; some of it is out of date.

## code.qmd

Above `Code and data for my papers are archived on Zenodo and Dryad. Most of the code lives on Gi`:

> From the author's Zenodo and Dryad records (design/sources/public-records.md).
> Each item is a ::: {.pub} block: the year, then a ::: {.ref} block with the
> title linked to its DOI and the authors as given in the record, plus the
> GitHub repository where there is one. Copy a block to add an item.

## es/index.qmd

Above `::: {.hero}`:

> Versión en castellano de index.qmd en el commit 063036b.

Above `::: {.tiles}`:

> Las fichas enlazan a páginas que solo están en inglés; lo dice la
> línea que sigue a la cuadrícula, no cada ficha.

## es/join.qmd

Above `El grupo trabaja en dispersión, modelos de distribución de especies y los datos en que se`:

> Versión en castellano de join.qmd en el commit 7b77c69.

## es/outreach.qmd

Above `## Charlas grabadas`:

> Versión en castellano de outreach.qmd en el commit 62abe41.

Above `::: {.clip}`:

> La misma animación que en outreach.qmd; cómo se hace y de dónde salen
> los datos está en los comentarios de esa página.

## es/teaching.qmd

Above `La docencia es una de las partes más gratificantes de mi trabajo. Pocas cosas satisfacen t`:

> Versión en castellano de teaching.qmd en el commit 77296da.

## index.qmd

Above ````{=html}`:

> Person schema. Keep every value matching the hero, the footer and the research themes.

Above `::: {.hero}`:

> Home page. Every section is a fenced div (::: {.class}) styled in
> styles/lattice.scss.
> Publications and news are not written here: they come from
> data/publications.yml (entries with `selected: true`) and data/news.yml
> (latest eight) through the listings declared above, rendered by the
> templates in _templates/. To add a paper or a news item, edit the YAML.
> Projects are ::: {.tile} blocks inside ::: {.tiles}; see the comment above
> them for how to add one or swap a photograph in.
> The landscape band is CC BY-SA 4.0 (Wikimedia Commons): keep the credit
> line at the end of the page if you keep the image.

Above `::: {.lede}`:

> Lede adapted to the first person from the author's own Ecography
> Subject Editor bio (October 2026); "acoustic" added at his request.

Above `::: {.themes}`:

> The four themes, in his order: each is the question that theme is trying
> to answer, linked to the theme's own page, and one sentence. The long
> account lives on research/index.qmd and on the four theme pages, which is
> where it was duplicated from before. No photograph here: the figures on
> those pages carry captions and provenance, and a thumbnail of one on this
> page would carry neither.

Above `::: {.tiles}`:

> Project tiles (BRIEF.md sections 11 and 12). Each ::: {.tile} holds an
> ::: {.img} block and a ::: {.body} block: mono code line (acronym · years),
> a title whose link makes the whole tile clickable, one paragraph, then one
> plain sentence with role, host, PI or funder. A tile without a photograph
> uses ::: {.img .blank} with nothing inside; to add the photo later, replace
> that empty block with ::: {.img} and an image line (see the RIMed-Fauna
> tile).

Above `:::`:

> photo pending; see design/PENDIENTE.md

Above `:::`:

> photo pending; see design/PENDIENTE.md

Above `:::`:

> photo pending; see design/PENDIENTE.md

## join.qmd

Above `The group works on dispersal, species distribution models and the data behind both, at the`:

> Written from what this site already documents: the four research themes,
> the projects, and the degrees whose theses appear on the Team page. What
> is not settled yet is listed in design/PENDIENTE.md rather than guessed
> at here. NOTE: this repository is public and these comments are published
> inside the HTML. Keep anything personal or unverified out of them.

Above `For doctoral work there are three routes worth knowing: the national [FPU contracts](https`:

> Funding routes: only schemes with a live official page are named, and
> only as routes that exist, not as support that has been promised. Which
> calls would actually be supported is for him to say; see
> design/PENDIENTE.md.

## outreach.qmd

Above `::: {.videos}`:

> One ::: {.video} block per talk: an iframe from youtube-nocookie.com (the
> video id is the part after watch?v=), then a caption line. Videos load only
> when scrolled into view (loading="lazy").

Above `::: {.clip}`:

> The dark treatment of the stork tracks lives here rather than on
> research/intraspecific.qmd, which keeps the pale version: this one is a
> piece of communication and it sits beside the newspaper supplement that
> covered the same study. Built by
> design/tools/make-stork-night-animation.R from the derived table
> design/data/stork-flyway-positions.csv. The Movebank files it reduces are
> not in this repository, nor is the column of personal names one of them
> carries; the provenance is in design/data/README.md. preload="none" keeps
> the video off the wire until the reader presses play, and Quarto does not
> trace poster=, so the poster frame is listed in _quarto.yml under
> resources. See design/PENDIENTE.md 3terdecies for why this version has no
> calendar dial.

Above `![Birdwatching session during a field course.](images/derived/outreach-field-1400.webp){fi`:

> images/derived/outreach-field-1400.webp is a downscaled copy of
> images/outreach-field.jpg made by design/tools/derive-images.sh;
> the original is untouched.

## projects/index.qmd

Above `<!--`:

> Active projects are ::: {.tile} blocks inside ::: {.tiles} (BRIEF.md
> sections 11 and 12): an ::: {.img} block (a photograph, or ::: {.img .blank}
> with nothing inside until one exists), then ::: {.body} with a mono code
> line (acronym · years), a title, one paragraph and one plain sentence of
> facts (role, host, PI, funder, team). When the title is a link the whole
> tile is clickable. Past and applied projects are ::: {.project} rows: code
> line, title, paragraph and a sentence of facts. Copy a block to add a
> project.

Above `::: {.filters items=".tile, .project" keys="status involvement" labels="status:Status,invo`:

> Filters: every tile and row carries status="current|completed" and
> involvement="pi|team". js/filter.js builds the buttons from these values,
> so a new project only needs the two attributes.

Above `:::`:

> photo pending; see design/PENDIENTE.md

Above `:::`:

> photo pending; see design/PENDIENTE.md

Above `:::`:

> photo pending; see design/PENDIENTE.md

## projects/intradisp.qmd

Above `::: {.plot}`:

> Figure 1 of the 2023 paper, reproduced rather than redrawn. The paper is
> open access under CC BY-NC 4.0, which permits non-commercial reuse with
> attribution, so the credit line stays in the visible caption and not in a
> fold. The panel at the left plots EURING ring recoveries; it is the
> published, aggregated figure and not the underlying records, which are
> not in this repository and may not be redistributed. Extracted from the
> publisher's PDF at 300 dpi; see design/data/README.md.

Above `- **Guillermo Fandos** (PI)`:

> People who work with him but are not on the project are listed under
> People I work with instead of here. See design/PENDIENTE.md.

Above `::: {.funders}`:

> The university's arms, from images/logos/ucm.svg, which is a PNG under an
> .svg name and whose provenance is not recorded; see design/PENDIENTE.md.
> Reproduced whole and not recoloured.

## projects/rangestep.qmd

Above `::: {.plot}`:

> Built by design/tools/make-rangestep-figure.R from the figure in the
> submitted proposal. The author's own panels are kept; web icons, stock
> silhouettes and logos are replaced by drawings, PhyloPic silhouettes and
> plain text; the calibration map and the forecast are schematic, with
> simulated values, because a figure here may be a diagram but not a
> result. Sources and licences: design/sources/rangestep-figure/README.md.

Above `::: {.funders}`:

> The mark and the sentence are the Agencia Estatal de Investigación's own,
> not this site's. Both come from the AEI's publicity generator for the line
> and call year of this grant, Proyectos de Generación de Conocimiento 2025,
> at aei.gob.es/ayudas-concedidas/comunicacion-publicidad-ayudas-concedidas,
> which supplies the English wording and the combined MICIU + AEI file. The
> AEI's guide of 9 October 2026 requires the grant reference to appear
> beside the two marks, forbids translating the text inside them, and allows
> only the combinations it publishes, so the file is reproduced whole.

## projects/remined.qmd

Above `::: {.project-logo}`:

> The logo is the project's own, taken from its official site at the
> Universidad de Murcia (https://www.um.es/web/rimed-fauna/). It belongs to
> the project, not to this site: it identifies RIMed-Fauna here and is not
> altered or recoloured.

Above `::: {.clip}`:

> Project footage, served from this site rather than from a third party.
> preload="none" keeps both files off the wire until the reader presses
> play. The camera's own banner (date, time, temperature, camera id) is left
> in the frame: it is what the record looks like. Two clips, day and night,
> because that is how the cameras work.

Above `::: {.funders}`:

> The institutional band of the Gobierno de España with the Ministerio para
> la Transición Ecológica y el Reto Demográfico and the Organismo Autónomo
> Parques Nacionales, taken from the file the project publishes on its own
> site at the Universidad de Murcia. No element of the mark is altered; a
> flat grey rectangle left in the top right corner of that file by whoever
> exported it, outside the band and above the text, is set to the white it
> sits on. The grant reference is not published on the project's site and is
> left out rather than guessed; see design/PENDIENTE.md.

## publications.qmd

Above `For a complete and up-to-date list, see my [Google Scholar](https://scholar.google.es/cita`:

> Both lists are built from data/publications.yml (newest first) by the
> template in _templates/publications.ejs.md. To add a paper, copy one entry
> in the YAML file; nothing on this page needs editing. The year buttons
> are built by js/filter.js from the years in the list.

## research/conservation.qmd

Above `::: {.plot}`:

> Built by design/tools/make-bear-figure.R from the derived table
> design/data/bear-range-iberia.csv, which design/tools/extract-bear-range.R
> reduces from the model output of the paper's own project repository. The
> rasters are not in this repository; the provenance is in
> design/data/README.md.

## research/dispersal.qmd

Above `::: {.plot}`:

> Built by design/tools/make-kernel-figure.R from the estimates published
> with the paper cited in the caption. The silhouette is a threshold of one
> of my own photographs of a griffon vulture in flight, so it is the species
> it names. See design/tools/extract-kernels.R for the parameterisation.

Above `::: {.plot}`:

> Built by design/tools/make-flyway-map.R from design/data/flyway-tracks.csv,
> which design/tools/extract-movebank-flyways.R reduces from four CC0
> packages of the Movebank Data Repository. The raw packages are 175 MB and
> are not in this repository; the derived table holds coordinates and an
> anonymous individual number and nothing else. Every DOI in the figure and
> in the caption was read from each package's own metadata, not from
> memory. See design/data/README.md.

## research/forecasting.qmd

Above `::: {.plot}`:

> Built by design/tools/make-gbif-globe-animation.R from the two derived
> tables design/data/gbif-effort-*.csv, which design/tools/extract-gbif-effort.R
> pulls from two different GBIF APIs, plus design/data/relief.rds from
> design/tools/extract-relief.R.
> 
> The density tiles MUST be asked for in EPSG:3857. In EPSG:4326 the same
> endpoint returns totals that are wrong in both directions by factors of
> thousands, and every version of this figure before 9 December 2026 drew
> that fiction. The extraction script now checks a sample of hexagons
> against exact counts and warns if they stop agreeing. The tile totals are
> about twice the true count even when right, so no number on screen comes
> from them; the counter and the bars come from the occurrence search API,
> which returns exact counts. Land only: the counter counts records inside
> a GADM country, and the map keeps the hexagons with any land in them,
> drawn on that land. Nothing is downloaded in bulk, so there is no
> download DOI to cite. See design/data/README.md.

Above `::: {.plot}`:

> Built by design/tools/make-monitoring-cycle.R, in two layouts: a loop for
> the desktop column and a single column for a phone, where the loop would
> shrink its labels to a few pixels. A generic season of camera-trap and
> acoustic monitoring, not a particular study. The coast, borders and relief
> are Natural Earth; the occupancy on the map is simulated from a fixed
> seed and shows no species data.

## research/index.qmd

Above `My research aims to understand the ecological processes that drive the distribution and ab`:

> The four themes, in his order, each heading linking to the theme's own
> page. The opening paragraph is his own, from design/sources/author-texts.md.
> The questions and the paragraphs under them are condensed from the longer
> text he wrote for those four pages, which still carries it in full; no
> claim, figure or citation here is new. The line of projects at the foot of
> each theme names only projects with a page on this site.

## research/intraspecific.qmd

Above `::: {.clip}`:

> Built by design/tools/make-stork-flyway-animation.R from the derived table
> design/data/stork-flyway-positions.csv, which design/tools/extract-movebank-storks.R
> reduces from the two files published in the Movebank Data Repository. Those
> files are not in this repository, and neither is the column of personal
> names one of them carries; the provenance is in design/data/README.md.
> preload="none" keeps the video off the wire until the reader presses play,
> and Quarto does not trace poster=, so the poster frame is listed in
> _quarto.yml under resources.

## teaching.qmd

Above `**[Experto en Aplicaciones Bioinformáticas en Biodiversidad, Ecología y Evolución](https:/`:

> The official name, the role and the hours come from the certificate
> issued by the UCM Centre for Continuing Education, which is not in this
> repository. The course runs to 150 hours (20 ECTS); the 30 hours are the
> teaching, in the macroecology module and the tutored-projects module.
> The old link, www.ucm.es/bioinformatica-biodiversidad, now returns 404.

## team.qmd

Above `## The group`:

> Each person is a ::: {.person} block: a photo slot, a name, a role line
> and one paragraph. When a photograph exists, put
> ![](images/people/name.jpg){fig-alt="..."} inside the .photo-slot div; the
> empty div renders as a small hairline box (4:5) until then, and the same
> box frames the photograph.
> A section is a plain ## heading followed by its content.

Above `::: {.person}`:

> Each paragraph below is written by the person (60 to 80 words, third
> person). Until it arrives the block shows only the photo slot, the name
> and the role line; paste the paragraph where the marker is.
> His own paragraph above is the exception, and is in the first person
> like the rest of this site.

Above `:::`:

> photo pending; see design/PENDIENTE.md

Above `:::`:

> paragraph pending; see design/PENDIENTE.md

Above `:::`:

> photo pending; see design/PENDIENTE.md

Above `:::`:

> paragraph pending; see design/PENDIENTE.md

Above `:::`:

> photo pending; see design/PENDIENTE.md

Above `:::`:

> paragraph pending; see design/PENDIENTE.md

Above `::: {.spine}`:

> Master's theses under way, in alphabetical order by surname. No academic
> year is given, because a thesis in progress has no year of record until it
> is defended; it gets one when it moves down to Former students. An expected
> date of defence appears only where the work runs long enough that its
> absence would be confusing. Where a topic has not been settled the entry
> says so, rather than describing a plan that may not survive. Unlike that
> list, this one is not restricted to certified supervisions: some of these
> are agreed and not yet signed. A Spanish title appears only where a proposal
> has been filed with one; where there is none, the entry says what the work
> is about instead of inventing a title. No grades and nothing personal.
> NOTE: this repository is public and these comments are published inside
> the HTML. Keep anything personal or unverified out of them.

Above `At the Universidad Complutense de Madrid unless another institution is named. Thesis title`:

> Only certified supervisions are listed here, with the academic year, the
> degree and the title of the thesis as defended. Grades are deliberately
> left out: they are personal data and add nothing on a public page. Titles
> stay in Spanish (lang="es"); translating a thesis title would invent a
> title that does not exist. Co-supervisors and the tutor/co-tutor role are
> not shown either; add them if you want them.
> NOTE: this repository is public and these comments are published inside
> the HTML. Keep anything personal or unverified out of them.
> What is still missing from this list is recorded in design/PENDIENTE.md.

Above `::: {.spine}`:

> The thesis, its author's full name and the date of defence are the UCM
> research record's own, at produccioncientifica.ucm.es. That record names
> three directors, José Luis Tellería, Juan Manuel Guayasamín and Rafael
> Márquez, and a tribunal of five, and does not list the academic tutor at
> all, so the role in this heading is not confirmed by it either way.
