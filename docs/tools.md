# Developer tools

> **Where this lives.** The package, these scripts and docs are the [zubuvzpevnik-package](https://github.com/Woromi/zubuvzpevnik-package) repository. A songbook checkout (ZubuvZpevnik) has it as a submodule at `zubuvzpevnik/`, so from the songbook the commands below are `zubuvzpevnik/scripts/<tool>`; the tools find the songbook above the package, or take `--songbook DIR`.

Five tools under `scripts/`. None of them affects the build; all are
conveniences for after adding songs and before a release. Only `checkpaper.py`
ever edits files, and only when asked with `--write`.

All of them read song files through one module, `scripts/songfile.py` — comment
stripping, brace matching, the `\beginsong` prelude, finding the files and
printing `--json` — so
they cannot drift apart in what they think a song says. It holds no policy: what
counts as a problem lives in the tool that reports it.

Every tool takes `--json` for a report another program reads instead of a
person — see [Machine-readable output](#machine-readable-output).

- [`checksongs.py`](#checksongspy--metadata) — metadata and text that will not
  render
- [`checkkeys.py`](#checkkeyspy--keys) — `key={}` versus the chords actually
  written
- [`checkpaper.py`](#checkpaperpy--paper-fit) — `pap={}` versus what actually
  fits on a page, and how the books lay the pages out
- [`checklyrics.py`](#checklyricspy--lyrics-against-the-web) — the lyrics
  against lyric and chord sites
- [`checkorder.py`](#checkorderpy--book-order) — a book's song order against
  its title index

## `checksongs.py` — metadata

```bash
scripts/checksongs.py                    # report all issues across songs/
scripts/checksongs.py --missing tem      # only songs missing a tempo
scripts/checksongs.py --csv > meta.csv   # dump all metadata to a spreadsheet
scripts/checksongs.py songs/chords/Ayreon   # check one folder
```

| Option | Effect |
|---|---|
| `--all` | also list clean songs |
| `--missing FIELD[,…]` | report only songs missing those fields |
| `--no-orphans` | skip the unreferenced-song check |
| `--csv` | emit CSV of all metadata instead of a report |
| `--json` | emit the report as JSON ([shape](#checksongspy)) |
| `--strict` | exit non-zero on warnings and orphans too |

Exit status: 0 clean, 1 errors (or warnings with `--strict`), 2 nothing to scan.

CI gates on the plain run, not `--strict` — see
[building.md](building.md#continuous-integration) for why. `--strict` is for a
deliberate cleanup pass, when you want the whole backlog to show up as failure.

### What it checks

**Metadata.** The required `by` key; recommended keys per song kind (`lang`,
`key`, `tem`, `tun` for chord songs, `key`/`tem` for instrumental tin-whistle
ones — `pap` is deliberately not among them, since a song that fits nothing
correctly has none); unknown keys, which are almost always typos; `lang` values outside the
recognised set; `pap` values outside the paper sizes the classes know, which
would silently match nothing; a `met`/`cap` that is not `n/d` / a fret number;
measure bars with no `met`, whose first bar would then show no meter; and structural damage such as a missing
`\endsong`. The tiers, the language list and the paper list are constants at
the top of the script — edit them when introducing a new language or paper.

**Orphans.** Songs under `songs/` that no project `\input`s, and so appear in no
songbook. Project files are comment-stripped first, so a song parked behind a
`%` counts as unreferenced — commenting a song out of every project is exactly
how songs go missing.

**Text that will not reach the PDF.** The books set text in Open Sans, which has
no arrow and no musical-accidental glyphs. LuaLaTeX does not fail on a missing
character: it logs *Missing character* and drops it, so the build stays green
while the character silently vanishes.

| Reported | Severity | Why |
|---|---|---|
| `→` and any U+2190–U+21FF, `♭`, `♯`, `♮` | error | no glyph in Open Sans, dropped silently |
| `\textrightarrow` | error | resolves through the text font, so it drops too |
| `\flat`, `\sharp` | warning | render, but not the way the chords do |
| `Bb`-style flat in `key={}` or `\[Bb…]` | warning | typesets as the literal letters |
| `\[N.C.]` written out | warning | the `C` is a note name, so a `\transpose` moves it — use `\[\nochord]` |
| `Bb`-style flat in a bass note, `\[C/Bb]` | warning | the same, after the slash |
| B♭ as `B&`/`B\flt`, or `H`, against the song's naming | error | see below |
| a chord (`\[…]`, `^`) inside a `\multivoice` voice | error | it belongs right before: `^{\multivoice{…}{…}}` |
| a `\gtab` diagram with no finger numbers | warning | the merged chord chart shows them side by side, so a bare one stands out; add them after a colon, `\gtab{Am}{X02210:002310}` |

**B and H.** Czech and Slovak songs are read in German naming, as their chords
print: `B` is B♭ and `H` is B♮. An English B♭ (`B&`, `B\flt`) in such a song is
read as B♭♭, and an `H` in an English song is no note at all, so either is an
error — in chords, `\gtab` diagram names, `key={}` and `tun={}`. In a Czech
`tun={}` a bare `B` among flattened strings is the B♭ string of a half-step-down
guitar; among natural strings (`D A D G B E`) it was meant as B♮ and has to be
`H`.

**Typo hints** (`--typos`, off by default). A sung word the whole songbook uses
once, while a spelling that differs from it by a slip of the keyboard is used
four times or more: a diacritic alone (*sťastná*/*šťastná*), a doubled letter
(*neeed*), or a lost or extra letter inside the word (*dětsví*/*dětství*). A
different letter altogether (*kopec*/*konec*) or a change in the last two
letters (*smutný*/*smutně*) is far more often another word or an inflection and
is not reported, and in an English song a word `aspell` knows is skipped too.
It is a hint, not a check: Slovak lines and names show up among real slips.

`\rightarrow` and `$\rightarrow$` both *do* render — they resolve through the
math font — which is why the house spelling for a modulation is
`key={Cm\rightarrow C}`, with no space before the arrow (the space after is
TeX's control-word delimiter and is swallowed, so it prints tight on both
sides).

For accidentals the house rule is `songs`' own `\flt` and `\shrp` everywhere.
`\flt` sets `$\flat$` smaller and raised, and `\shrp` is a raised superscript
`#` rather than the musical ♯, so mixing them with the math-mode macros makes a
prelude's accidentals disagree with the printed chords. There is no natural
equivalent in `songs`, so `♮` has to be `$\natural$`. Inside a chord, write `&`
and `#`, which `songs` renders with the same glyphs.

## `checkkeys.py` — keys

Checks each song's `key={}` against the chords actually written, and proposes
one for songs that have none.

```bash
scripts/checkkeys.py                  # disagreements, most certain first
scripts/checkkeys.py --validate       # agreement stats over the whole database
scripts/checkkeys.py --missing        # propose a key for songs lacking one
scripts/checkkeys.py --all            # show every song, not just disagreements
scripts/checkkeys.py --explain PATH   # why a key was detected: scores and workings
scripts/checkkeys.py --parts PATH     # detect a key per song part
```

It is a heuristic helper, not an authority. Keys are genuinely ambiguous —
relative major/minor, modal songs, songs that modulate or end away from home —
so treat disagreements as *worth a look*, not *wrong*. It never edits files.
`--validate` reports agreement with the database, and is the regression check
after touching any of the rules below.

### Reaching sounding pitch

`key={}` names the key the song *sounds* in, so the written chords have to be
shifted before they can be scored:

- **`\transpose`** is applied the way `songs.sty` does it — see below.
- **`cap={n}`** / **`\capo{n}`** adds *n* semitones. The projects do not enable the `songs`
  `transposecapos` option, so capo is a separate axis and the `\[chord]` shapes
  are what you actually finger.
- **`tun={}`** counts only when the detuning is *uniform*: a half-step-down
  guitar transposes every shape you finger, so a fingered `Am` sounds `G♯m`. A
  drop tuning like `D A D G B E` retunes one string and the shapes still sound
  as written, so it shifts nothing. String names follow the song's naming,
  as its chords do — in a Czech song `B` is B♭ and `H` is B♮, which
  `checksongs.py` enforces.
- **Paper variants:** only the A4 branch of `\iflargepaper…\else…\fi` is read.
  `key={}` is one key for every paper, and an A5 branch may re-finger the song
  with a capo of its own.
- **Note naming** follows `lang`: Czech and Slovak read H = B♮ and B = B♭.

### `\transpose` is block-scoped

`songs.sty` advances `\SB@transposefactor` without `\global`
(songs.sty:1806), and every song part is a TeX group
(`\SB@beginverse` opens `\vbox\bgroup\begingroup`, `\SB@endverse` closes it), so
a `\transpose` inside a part reverts at `\endverse`. Several in one part do add
up. One *outside* any part — typically right after `\beginsong` — stays in force
for the rest of the song, which is how a song gets printed at a pitch other than
the one it was transcribed in.

So the shift in force between parts is the song's home level, and a part
transposed away from it is a mid-song modulation. Since `key={}` leads with the
home key, only chords at the home level are scored; such songs are tagged
*(modulates)*.

### Replayed chords

A `^` marker replays the next chord a part memorised, and half the corpus writes
its chords once and repeats them with carets. Those are expanded — that is what
lets `--parts` see a part with no `\[chords]` of its own.

Replays feed the **per-part** view only, never the pooled chord count. A
repeated verse would otherwise multiply its progression by the repeat count,
scaling the chord-frequency term while the fixed cadence bonuses stay put, and
diluting the very signals that separate a key from its relative. Counting each
written progression once is measurably better: pooling replays costs 2 points of
corpus agreement.

The model of the registers mirrors [the package's](internals.md#chord-memory),
including the subtlety that `\memorize` repoints `\SB@creg` but not the replay
tail `\SB@ctail`, so a part whose own register is empty memorises into it while
its `^` markers still replay the default register. A `^` inside a `\chordsoff`
run is a no-op in TeX that this does not model, so a handful of carets in such
runs are read as replays that TeX skips.

### Scoring

All 24 keys are scored against the chord list:

| Signal | Score |
|---|---|
| chord is diatonic in the key | +1 per occurrence |
| right root, "wrong" quality (7th/sus/…) | +0.3 |
| out-of-key chord | −0.5 |
| song ends on the tonic | +6 |
| song starts on the tonic | +3 |
| tonic never appears | −4 |

The minor triad set includes the borrowed major V and major ♭VII common in folk
and pop. Widening it further — Dorian IV, Mixolydian ♭VII — measured
net-negative; modal songs ride the cadence bonus instead.

**Truncated reprises.** An abbreviated final chorus ("first line…", the rest
commented out) stops mid-phrase, so its last chord is not a cadence. A part
whose chord sequence is a strict prefix of a longer part of the same type *and*
whose text is elided with `...` is skipped when deciding what the song ends on;
the last complete part supplies the ending instead.

**Modulation from the parts.** The pooled chords are the wrong evidence for a
song that plays in more than one key, so two per-part signals can override them:
two parts of the same type that are the same progression at a different pitch
(the song writes its modulation out rather than using `\transpose` — then the
opening key is the one to name), or every part agreeing on a key on its own when
only the pooled set disagrees (a modal song whose pooled chords fit a
neighbouring key better). "Their detected keys differ" is deliberately *not* a
signal: verses commonly detect differently just from being short and ending on
different chords, and acting on it measured 4 songs fixed against 14 broken.

### Reading the output

Each disagreement carries a **margin**: how far the detected key outscored the
best of the stated ones, or the runner-up when nothing is stated. It is a score
gap, not a probability. Reports sort by it, so the top of the list is where the
chords least support what is written. A margin of 0 means the stated key scored
just as well and the sort merely broke a tie — reported as `tie` and kept as
quiet as a match. The gap grows with song length, so only compare margins
between songs of similar size.

`--parts` is the tool for a song that will not settle: it scores every part on
its own, which is what separates a verse's key from a chorus's, and pools by
part type because one verse is often too short to settle a key where four are
not. When the part types split cleanly into two unrelated keys, the report
suggests the compound key to write.

### Songs in two keys

A song whose parts sit in different keys names them all, home key first —
`key={Cm→C}` for a minor verse opening into a major refrain. Detecting any of
the listed keys counts as agreement; the finer verdicts (*relative*, *parallel*)
compare against the home key. `→`, `->`, `,` and `;` all separate. This is not
what `\transpose` marks: `\transpose` reprints the chords at a new pitch, while
a modulation like this leaves the printed chords alone and shifts where the
music comes to rest.

### Tin whistle songs

Skipped in directory scans: they are melody tabs with no `\[chords]` to check,
and their key is fixed by the tune's sharps and flats. Their `key` field reads
`<song key> (<whistle> whistle)`, where the parenthetical names the whistle the
tune is *playable on*, not the key. Pass such a file explicitly to analyse it
anyway; the parenthetical is stripped before comparison.

## `checkpaper.py` — paper fit

Every song is written for A4; a song is only usable in an A5 book if it *also*
fits A5, which usually takes tightening it by hand. The `pap={}` key records
which sizes a song has been checked on, and this script both reports the flags
and re-measures them. `--layout` goes one step further and asks the books
themselves where their songs came out.

```bash
scripts/checkpaper.py                     # which songs are marked for which paper
scripts/checkpaper.py --summary           # counts and the per-project check only
scripts/checkpaper.py --measure a5        # typeset everything on A5; what really fits
scripts/checkpaper.py --measure a5 --write  # ... and record the answer in the songs
scripts/checkpaper.py --layout            # build every book; check where its songs landed
```

| Option | Effect |
|---|---|
| `--summary` | counts and the project table, without the song lists |
| `--measure PAPER` | typeset every song on `PAPER` and compare with the flags |
| `--layout` | build every project and check the pages its songs came out on |
| `--write` | with `--measure`: write the measured result into the song files |
| `--keep` | keep the probe build directories for inspection |
| `-v` | echo LuaLaTeX's errors |
| `--strict` | exit non-zero on any disagreement |
| `--json` | emit the report as JSON ([shape](#checkpaperpy)) |

### What `pap={}` means

`pap={a4,a5}` says the song fits **one page** of each size listed;
`pap={a5x2}` says it fits **two facing pages** of A5 — a spread, which is read
and played through without turning the page. Every size a song is known to fit
is written down, so **no key means none of them** — the state of a song too
long even for one A4 page, and of a song nobody has measured yet. There is no
second spelling of that: `--write` takes the key out rather than writing an
empty one. The build says so on every paper, which is what surfaces an
unmeasured song.

Only A5 has the `x2` spelling, because only its classes are two-sided.
`velkyzpevnik` is one-sided `article`, so nothing there puts the second page of
a song opposite the first, and a song needing two A4 pages still fits nothing —
which is what keeps the A4 build listing it.

**`x2` is written by hand.** `--write` never adds it. Two measured pages mean
either a song meant to open across a spread or a song nobody has tightened onto
one page yet, and nothing on the page tells those apart — so `--measure` lists
them and leaves them alone, and marking one is a decision about the song. What
`--write` does record is the plain mark: it adds `a5` to a song that fits one
page, takes the mark off a song that no longer does (a song that now spills onto
a second page loses `a5` and is listed with the `a5x2` hint), and narrows a
hand-written `a5x2` back to `a5` once the song has been tightened.

Fitting is not the same as being *used*: a song marked `a5x2` is a song the
camp booklet *could* carry on a spread, not one it does.

Each `--measure` run only records the paper it measured, so a new song wants
both (`--measure a4 --write`, then `--measure a5 --write`) before its key is
the whole answer.

A stale key does not need this script to be noticed, though: the package itself
warns during a build when a song marked for one page came out on more (see
[internals.md](internals.md#paper-fit)). `--measure` is still what re-derives
the key; the build warning is what tells you to.

The paper a book is being typeset on is not declared anywhere — `zubuvzpevnik.sty`
reads it off `\paperwidth`/`\paperheight` at `\begin{document}`, after
`geometry` has had its say, and matches them against the `\zub@paperis` lines
there. So the name cannot drift from the paper option the class passed to
`\LoadClass`, and a new size needs one line in one place. A page that matches no
line warns once and turns the per-song check off, since there is nothing to
check against.

Every song whose `pap` does not list the paper being typeset gets a LaTeX
warning, with no way to opt out: building the camp book lists the songs nobody
has checked at that size, and building the A4 book lists the three that need
two pages there.

### How `--measure` decides

It typesets the whole database as one songbook, in the class for that paper and
with the options the projects pass (`chorded, onesongcolumn, noshading`), so
the measurement is the real layout — including the `\iflargepaper` branches a
song uses to shorten itself on small paper.

`\spenalty=-10000` starts every song on a fresh page, so no song can be
lengthened or shortened by its neighbours and a subset measures the same as the
whole. Song start pages come from the page numbers `songs` writes into the raw
index file (`obsah.sxd`), and the probe sets `\pagestyle{empty}` so that the
*blank* page a forced break sometimes leaves behind can be told apart from a
page the song really spilled onto; blank pages are not counted against a song.

The probe builds in a temporary directory with `build/tmp-ly` symlinked in, so
it shares the LilyPond cache with the real builds and a re-measure costs no
LilyPond runs.

It is a measurement, not an opinion: run against the 58 songs of the 2025 and
2026 camp books it reproduces those PDFs page for page, including the two songs
that take two pages there.

### Lines that do not fit either

A song line too wide for the column is not an error — TeX breaks it like any
other paragraph and sets the tail on a second line, with the chords still over
the words they belong to and the shape of the verse gone. Nothing is logged: an
overfull box only happens where TeX could not break at all.

So the probe asks TeX directly. `\SB@par`, which songs.sty ends every song line
with, is patched to look at `\prevgraf` — the number of lines the paragraph
just came out as — and to write down any line that came out as more than one.
A song with such a line **does not fit that paper**, however few pages it takes,
and `--write` takes the mark off. `--measure` counts them at the end of its
report, which is the only place that number is worth reading.

The report names the line: chorus lines are counted from the start of the
chorus rather than of the file, because `\insertchorus` replays the chorus from
its own captured source (see [internals.md](internals.md#source-capture)), which
is also why one wide chorus line is reported once however often it is printed.

The patch reports itself into the same file, so a `songs.sty` whose `\SB@par`
has changed shape fails the run instead of quietly measuring nothing.

### What `--layout` checks

Page counts say what a song needs; they do not say what the book gave it.
`--layout` builds every project the way its own `build.sh` does — one pass, in a
temporary directory, with no index files, which moves no song because the
hardback puts its indexes last and the camp booklet holds its front matter to
the two pages the class checks for itself — and then reads the book back:

- **A song on two pages has to sit on a spread.** `songs.sty` already arranges
  that in a two-sided book: it will not start a two-page song on a right-hand
  page. So this is a check that the arrangement held, not a demand.
- **No blank page between songs.** That is the price of the arrangement: when a
  two-page song comes up on a right-hand page, the package pushes it over and
  leaves the page behind empty. Nothing in the build says so, and the fix is
  never in the song — it is to move a one-page song earlier or later.
- **A song over two pages** is reported for information: no ordering of the book
  can spare it a page turn.

Two numbers have to be tied together for that, and neither is in the PDF text.
The page a song starts on comes from the index data file, in the page numbers
the book prints; which *sheet* that is does not follow from it, because a book
with a cover restarts the counter at its first song. So the run also records the
page counter of every sheet as it ships, in order, which pins the two together —
and the printed page style is forced back to plain numbers first, so a front
matter counted in roman numerals or letters cannot hide the number.

A song's own page count comes from the `--measure` probe rather than from the
book, since a book cannot say where a song stopped and its blank page began.
`--layout` therefore measures every paper its projects use before it starts.

It reproduces the real books: the 2025 camp booklet's two-page songs come out on
sheets 10–11 and 30–31, which is where they are in `tabor2025.pdf`.

## `checklyrics.py` — lyrics against the web

`scripts/checklyrics.py SONG.tex …` fetches the song from lyric and chord
sites (velkyzpevnik.cz, Genius, AZLyrics, a lyrics API, akordy.kytary.cz,
pisnicky-akordy.cz and the song's own `src=`) and compares the sung words, word
by word, with each page that holds the song. It prints only the words that
differ, with two words of context and the file's line — never the lyrics.

Every site gets one vote, the song's own source included: a tab is as often
where a mistake came from as where it was checked, so it is not the reference.
A difference is shown when at least `--min` sites (default 2) agree on it;
`--min 1` shows what a single site says too, which is a lead to check by ear,
not a finding. `--url` adds a page of your own.

What it reads is the A5 variant (the `\else` branch of `\iflargepaper`), the
chords and the markup removed. A page matching the song less than half is
ignored — it is another song, a menu page or a bot check. Differences longer
than five words are verses the book leaves out and are not listed; apostrophes,
fillers (*oh*, *yeah*, *na na*) and the chord names and section labels a site
sets among the words are ignored too. Spelling styles (*dreamin'*/*dreaming*,
*sem*/*jsem*) do show up: they are variants, the decision is yours.

## `checkorder.py` — book order

`scripts/checkorder.py PROJECT.tex …` checks that a book prints its songs in
the order its title index lists them. It does not reimplement the sort: it
feeds the project's titles to `songidx.lua` with the same Czech locale
`buildindex.sh` uses, so Czech collation and the English articles sorted past
(*The Bard's Song* under B) come out exactly as in the printed index. Each pair
the book has the wrong way round is reported. Songs that belong together in
another order go between `\beginkeeporder` and `\endkeeporder` (README, *Song
order*): they keep their written order, and the block is checked as one entry,
sorted by its first song — *Day Six* stays ahead of *Day Seven*, as the numbers
go. (The `% checkorder: ok` comment of earlier versions is no longer read.) A book
ordered on purpose some other way, such as an album's track order, reports every
step it takes, unless the album is a block.

## Machine-readable output

`--json` swaps the report for one JSON object on stdout, for CI annotations,
the app or a script of your own. It changes the format only: the other options
choose what is reported exactly as they do for the text, the exit status is the
same, and progress and errors stay on stderr — a run that stops before
reporting (exit status 2, no songbook) prints nothing on stdout. Every object names its `tool`.
Paths are spelled as the text spells them — relative to the songbook, or as
given on the command line for `checkorder.py` and `checklyrics.py`. The
`message` fields are the text report's sentences; a program should go by the
fields next to them.

### `checksongs.py`

```json
{"tool": "checksongs",
 "songs": [{"file": "songs/chords/T/Song.tex", "title": "Song",
            "issues": [{"severity": "error", "code": "note-naming", "line": 4,
                        "message": "chord B&: B-flat is plain B in Czech naming ..."}]}],
 "orphans": ["Ayreon/Day"],
 "summary": {"scanned": 230, "clean": 172, "errors": 0, "warnings": 62, "orphans": 8},
 "fields": {"by": 230, "lang": 228, "key": 224}}
```

`songs` holds the songs with issues, every song with `--all`. `severity` is
`error` or `warn`; `line` is the first line it was found on, or null when the
check has no single line. `orphans` (and its count) is null with
`--no-orphans`. With `--missing` the object is only `songs`, each with a
`missing` list of fields instead of `issues`. The `code`s are stable:

| code | check |
|---|---|
| `parse` | no `\beginsong`, or unbalanced braces in the title or prelude |
| `song-count`, `unbalanced-song`, `empty-title` | structure |
| `missing-required`, `missing-recommended` | metadata keys |
| `unknown-key`, `unknown-lang`, `unknown-paper` | likely typos |
| `bad-meter`, `bad-capo`, `bars-without-meter` | `met` and `cap` |
| `bad-strum`, `strum-length` | `\strum`: strokes other than `D U x -`, a note value other than `[16]`, a pattern that is not whole `met` measures |
| `no-glyph`, `no-glyph-macro` | a character or macro the font drops |
| `math-accidental`, `ascii-flat`, `spelled-nochord` | accidentals and N.C. |
| `note-naming` | B and H against the song's naming |
| `chord-in-multivoice`, `gtab-no-fingers` | chords and diagrams |
| `typo` | a `--typos` hint |

### `checkkeys.py`

```json
{"tool": "checkkeys",
 "songs": [{"file": "songs/chords/X/Song.tex", "stated": "Dm", "stated_keys": ["Dm"],
            "detected": "D#m", "class": "mismatch", "margin": 18.5, "runner_up": "F#",
            "capo": 1, "tuning": 0, "transpose": 0, "modulates": false,
            "key_from_parts": null, "chords": 129, "split": null}]}
```

Keys are spelled with sharps in English naming (`A#m`), whatever the song's own
naming — all but `split.suggest`. `runner_up` is the second-best key of the
pooled chords, the one `margin` is measured against when no key is written. `class` is one of `match`, `tie`, `relative`, `parallel`, `mismatch`,
`propose` (no key written) and `no-chords`; `margin` is the score gap of
[Reading the output](#reading-the-output). `key_from_parts` is the reason the
parts overrode the pooled chords, and `split` is
`{"parts": [{"type", "key"}], "suggest"}` when the text report would say
*try key=…* — `suggest` is ready to paste. The songs listed, and their order,
follow the text: disagreements by margin, everything with `--all`, proposals
with `--missing`.

`--explain` lists every song given, adding `naming`, `first`, `last`,
`ending`, `chord_counts` and the top four `candidates` (`key`, `score`,
`relative`). `--parts` adds `parts` (each with `type`, `shift` from the home
level, `cut_short`, the sounding `chords` and its `best` three keys) and
`pooled` per part type. `--validate` is
`{"tool", "counts": {class: n}, "agreeing", "graded"}`.

### `checkpaper.py`

Without `--measure` or `--layout`:

```json
{"tool": "checkpaper",
 "songs": [{"file": "songs/chords/X/Song.tex", "title": "Song", "pap": ["a4", "a5"]}],
 "by_declared": {"(none)": 2, "a4,a5": 204},
 "per_paper": {"a4": 228, "a5": 204},
 "projects": [{"file": "songbooks/x/x.tex", "paper": "a5", "songs": 30, "marked": 29,
               "not_marked": ["X/Song"], "not_scanned": []}]}
```

`--summary` leaves out `songs`; a project of an unknown class has `paper` null
and nothing past `songs`.

`--measure PAPER` gives a `measure` object instead: `paper`, `class`, and
`songs` with every measured song — `pages`, `wide_lines` (`{"part", "line"}`:
`part` is `song`, whose `line` is the file's, or `chorus` or a numbered part
type, whose `line` counts from the start of that part), `marked` and `fits` as a `pap` entry would spell them
(`a5`, `a5x2` or null), and `change`: null when the flag agrees, else `add`,
`drop`, `tighten` or `offer` (fits a spread nobody has marked). Then
`not_measured`, a `summary` of the counts the text ends with, and `written`
with `--write`.

`--layout` gives `layout`, one entry per project (only `file` and a null
`paper` for a project of an unknown class): `class`, `paper`, `spreads`,
`songs`, `first_page`, `last_page`, `sheets`, `on_two_pages`,
`over_two_pages` and `notes`. A note is `{"severity", "kind", "song",
"message"}` plus the pages concerned; `warn` notes are the problems `--strict`
counts:

| kind | severity | extra fields |
|---|---|---|
| `page-turn` | warn | `pages` |
| `blank-page` | warn | `page`; `song` is the one after it |
| `squeezed` | warn | `measured`, `given` |
| `one-sided` | info | `pages` |
| `over-two-pages` | info | `pages` |
| `not-measured` | info | |

### `checklyrics.py`

```json
{"tool": "checklyrics",
 "songs": [{"file": "songs/chords/X/Song.tex",
            "sources": [{"site": "genius.com", "match": 0.93}],
            "differences": [{"line": 17, "words": "", "alternative": "barbarian",
                             "before": "runs cold", "after": "cries from",
                             "sites": ["genius.com"]}]}]}
```

As in the text, only the words that differ and two words around them —
never the lyrics. `sites` are the sources agreeing on the difference; `--min`
still applies.

### `checkorder.py`

```json
{"tool": "checkorder",
 "projects": [{"file": "songbooks/x/x.tex", "songs": 15, "in_order": false,
               "out_of_order": [{"first": {"title": "All That Was", "input": "Ayreon/AllThatWas"},
                                 "second": {"title": "The Awareness", "input": "Ayreon/TheAwareness"}}],
               "error": null}]}
```

Each pair is one the index lists `first` but the book prints after `second`.
`error` is `no such file` or `no songs found`, and `in_order` is then null.

