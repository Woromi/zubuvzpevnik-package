# Zubův zpěvník

This repository, [zubuvzpevnik-package](https://github.com/Woromi/zubuvzpevnik-package), is the package, with its build scripts (`scripts/`: `build.sh`, the index sorter, `checkpaper.py` and the song linters) and the maintainer docs (`docs/`). The songs and the printed books live in the [ZubuvZpevnik](https://github.com/Woromi/ZubuvZpevnik) repository, which has this one as a submodule at `zubuvzpevnik/`; the Zpěvníkář app bundles its own copy. See `docs/building.md` for building a book and `docs/tools.md` for the linters.

A customization of the [songs](https://songs.sourceforge.net/) LaTeX package, styled to look like my old songbook originally written in Word.

To use this package in your own LaTeX documents, make it visible to LaTeX one of two ways: run `scripts/install.sh` to copy it into your home TeX tree (`~/texmf/tex/latex/`; `scripts/uninstall.sh` removes it again), or add this directory to `TEXINPUTS` without copying — the approach this repo's build scripts use. It locates its own LilyPond includes either way.

Everything here builds **on top of** the `songs` package — its manual still applies. This document only covers what `zubuvzpevnik` adds or changes. The package itself is thin: it loads `songs`, sets up fonts and layout, and then `\import`s the individual features (`feature/`) and song parts (`songpart/`); see [Source layout](#source-layout) for the module map.

## Contents

- [Writing a song](#writing-a-song)
- [Song metadata keys](#song-metadata-keys)
- [Song parts](#song-parts)
- [Repeating the chorus](#repeating-the-chorus)
- [Chords](#chords)
- [Language and filtering](#language-and-filtering)
- [Indexes](#indexes)
- [Transposing a song for one book](#transposing-a-song-for-one-book)
- [Large vs. small paper](#large-vs-small-paper)
- [Customization hooks](#customization-hooks)
- [LilyPond sheet music](#lilypond-sheet-music)
- [Document classes](#document-classes)
- [Package / class options](#package--class-options)
- [Source layout](#source-layout)

## Writing a song

A song is the standard `songs` `\beginsong … \endsong`, with the extra metadata keys below:

```latex
\beginsong{Song Title}[
    by={Artist Name},
    lang={english},
    key={Em},
    cap={2},
]

\beginverse
\[Em]Lyrics with chords \[G]inline,
written \[D]one line per \[H7]line.
\endverse

\beginchorus
\[C]Chorus lines \[D]here.
\endchorus

\endsong
```

Each lyric line is its own source line (the `songs` package breaks lines at the source newlines). Chords are written `\[chord]` immediately before the syllable they sit over; sharps use `#` (e.g. `\[F#m]`). Then `\input` the song from a project file inside a `\begin{songs}{obsah,obsahAutor}` environment.

## Song metadata keys

Keys go in the optional `[...]` argument of `\beginsong`. All are optional except `by`.

| Key   | Meaning |
|-------|---------|
| `by`  | Artist / author (drives the author index). *(from `songs`)* |
| `lang`| Song language — `czech`, `slovak`, `english`, … Selects hyphenation, chord naming, index sorting and `-l`/`-e` filtering. A bilingual song lists more, main one first: `lang={czech, quenya}` — only the first does all of the above; the rest tag the song (the website's language filter and counts, `checksongs.py`). |
| `key` | Musical key — see below. |
| `tun` | Instrument tuning. A uniform detuning (`E\flat A\flat D\flat G\flat B\flat E\flat`, or `Half-step down`) transposes every shape you finger, so it counts towards `key`; a drop tuning like `D A D G B E` retunes one string and does not. |
| `tem` | Tempo. |
| `met` | Meter, e.g. `3/4` (both numbers positive, or the build stops); shown at the song's first measure bar, or at an instrumental's opening repeat sign (`\lrep`). No `met` shows none (not `songs`' default 4/4). A song whose meter changes has no `met`: every meter, the first included, is a `\meter{n}{d}` in the body where it applies. |
| `cap` | Capo fret, e.g. `2`; the same as `\capo{2}` at the top of the song. A song whose capo moves has no `cap`: every `\capo{n}`, the first included, stays in the body. |
| `str` | Strumming patterns as `\strum` commands, e.g. `str={\strum{}{D-DU-UDU} \strum{R}{DUDUDUDU}}` — see below. |
| `ori` | Original song (for covers / translations). |
| `chr` | Chords used, shown above the song (e.g. `\gtab` diagrams). |
| `src` | Source URL (typeset as a link). |
| `pap` | Paper sizes the song fits **one page** of, e.g. `a4,a5`, or **two facing pages** of with the `x2` suffix, e.g. `a5x2`. Prints nothing. No key means none; see below. |
| `tags` | Comma-separated labels for the editor app, e.g. `fav, táborák` (`fav` marks a favourite). Prints nothing. |

`key`/`tun`/`tem`/`met`/`cap`/`str`/`ori`/`chr`/`src`/`pap`/`tags` are defined in `feature/metadata.cfg`; `lang` in `feature/lokalizace.cfg`. On large paper they are laid out in a box beside the title (see `\makeprelude`); on small paper they are omitted. `met` and `cap` are not in that box: they act at the start of the song body on every paper. `str` is in the box on large paper and under the capo note on small paper.

### Strumming patterns (`\strum`, `str`)

`\strum[16]{label}{pattern}` draws a strumming pattern — the shape of `\gtab{name}{frets}`. The pattern is one character per eighth note: `D` a down stroke, `U` an up stroke, `x` a muted chuck, `-` a skipped stroke. `\strum{}{D-DU-UDU}` prints ↓·↓↑·↑↓↑ — arrows, × and a dot for the skip, in the text font, evenly spaced, with a small gap after each bar. Spaces are ignored, so `\strum{}{D- DU -U DU}` is the same pattern. The optional `[16]` makes it one character per sixteenth: `\strum[16]{}{D-DUD-DU-UDUD-DU}` is one 4/4 bar. The label is printed like the other metadata labels, bold with a colon added — so write it without one: `\strum{R}{…}`, `\strum{konec řádku}{…}`. An empty label is **Strumming:**.

The song's patterns go in the `str` key, the way `chr` holds `\gtab`s; commas between them are allowed:

```latex
\beginsong{…}[by=…, met={4/4}, str={\strum{}{D-DU-UDU} \strum{R}{DUDUDUDU}}]
```

They print a row per pattern — **Strumming:** ↓·↓↑·↑↓↑, then **R:** ↓↑↓↑↓↑↓↑ — so the main pattern goes first and unlabelled. On large paper the rows are in the metadata box beside the title, right under the chord diagrams, right-aligned like the rest of the box. On small paper they go right-aligned on a line under the title, the `cap` note on the same line at the left — so one pattern beside a capo costs no extra line; a song with no room turns them off — see the switches below. A `\capo` written in the body stays where it is written. The box beside the title takes no room of its own, so a song with many box lines and a long first line can overprint it on large paper — check the page. A `str` holding no `\strum` prints nothing.

A `\strum` in the song body prints a note where it stands, e.g. at the part where the pattern changes: the label, then the pattern. Either way it shows only in chorded books, and only where strumming is switched on.

**Switching strumming on and off.** `\strummingon`, `\strummingoff`, `\strummingononsmallpage` and `\strummingoffonsmallpage` (the last two only on small paper, like `\chordsoffonsmallpage`) are scoped like any other switch: before the songs they set the whole book, inside a song they apply from there to its end, inside a part to that part. Strumming is on by default. A song's `str` block is decided once, at its first verse or chorus: a switch anywhere before that decides it, and the block stays in its place either way. So a song with no room on A5 says

```latex
\beginsong{…}[…, str={\strum{}{D-DU-UDU}}]
\strummingoffonsmallpage
\beginverse …
```

A switch after the first part only affects the `\strum` notes that follow it.

A pattern the package cannot read — a character other than `D U x -` and spaces, no strokes at all, a note value other than 8 or 16 — stops the build with an error naming it. With `met` set, a pattern that is not a whole number of measures (8 strokes in 4/4, 6 in 6/8, 16 with `[16]` in 4/4) only warns, as a one-off pickup can be meant. The bar is `met`'s, or 4/4 without it.

### Writing the `key`

**It names the key the song *sounds* in** — the shapes you finger, shifted by any global `\transpose`, by `cap`/`\capo{n}`, and by a uniform `tun`. A song fingered in `Em` shapes with `cap={4}` is `key={G\shrp m}`, not `key={Em}`; one fingered in `Am` shapes on a half-step-down guitar is `key={G\shrp m}` too.

**Note names follow the song's `lang`**, exactly as chord names do — so B-natural minor is `key={Hm}` in a Czech song and `key={Bm}` in an English one. Getting this wrong is easy and silent: `key={Bm}` in a Czech song reads as B-flat minor.

**Accidentals** use the `songs` package's own `\flt` and `\shrp` (`key={A\flt m}`, `key={G\shrp m}`). `\flat`/`\sharp` also render but draw a different glyph than the chords do, and a literal `♭`/`♯` has no glyph in the songbook font at all — LuaLaTeX drops it silently. Never spell a flat as a bare `b` (`Bbm`): it typesets as the letters.

**A song in two keys** names them all, home key first:

```latex
key={A\rightarrow Hm},        % verses in A, chorus in H minor
key={Cm\rightarrow C},        % minor verse opening into a major refrain
```

Write the arrow as `\rightarrow` with no space before it — the space after is TeX's control-word delimiter and is swallowed, so it prints tight on both sides. A literal `→` and `\textrightarrow` both resolve to a glyph the songbook font lacks and vanish from the PDF.

This is *not* what `\transpose` marks. `\transpose` reprints the chords at another pitch, for a verse that climbs a semitone; a modulation written out in the chords leaves them alone and just shifts where the music comes to rest. `scripts/checkkeys.py --parts` will tell you which parts sit in which key.

## Song parts

Inside a song you can use these parts (all but the chorus are verse-based and share the verse look):

| Part | Command | Label shown | Notes |
|------|---------|-------------|-------|
| Verse | `\beginverse … \endverse` | the verse number | *(from `songs`)*, numbers in bold |
| Chorus | `\beginchorus … \endchorus` | `R:` | looks like a verse, just indented more |
| Bridge | `\beginbridge … \endbridge` | `*` | |
| Pre-chorus | `\beginprechorus … \endprechorus` | `P:` | numbered and repeated like the chorus: `[n]` → `P1:`, `\insertprechorus` |
| Intro | `\beginintro … \endintro` | *(none)* | |
| Outro | `\beginoutro … \endoutro` | *(none)* | |
| Instrumental | `\begininstrumental … \endinstrumental` | — | chords only, fixed-width |

**Chorus.** Rather than the `songs` package's left-hand bar, the chorus is styled like a verse with a bold `R:` in place of the verse number and a slightly larger indent. It is still the `songs` chorus underneath. See also [Repeating the chorus](#repeating-the-chorus).

**Verse-based parts and your own.** Bridge/pre-chorus/intro/outro are created with one helper, so you can add more:

```latex
% \newSongPartType[setup]{name}{label}{indent-in-em}
\newSongPartType{solo}{S}{3}                  % \beginsolo … \endsolo, labelled "S"
\newSongPartType{interlude}{}{0}              % empty label = unnumbered (like intro)
\newSongPartType[\chordsonly]{guitarsolo}{}{0}  % chords-only (like instrumental)
```

The part renders as a verse whose number slot shows `label` and whose indent is `indent × em`. The label prints exactly as written — only a verse number gets the ordinal dot (`1.`) — so give a letter or a singer its colon, like `R:` and `P:`: `{A:}`, `{Ent:}`. An empty label prints no marker — that's how the unnumbered parts (intro/outro/instrumental) work. An optional `[setup]` runs extra code in the part body — pass **`\chordsonly`** (see below) to make any part chords-only.

**Repeatable parts.** The starred form, `\newSongPartType*[setup]{name}{letter}{indent}`, makes a part behave like the chorus: `\beginX[n]` prints as `letter` + `n` + `:` (`letter:` without a number), and `\insertX[n][setup]` / `\insertX*[n][setup]` reprint it in full or as the one-line reminder, exactly like [`\insertchorus`](#repeating-the-chorus). The pre-chorus is one: `\newSongPartType*{prechorus}{P}{3}`.

```latex
\beginprechorus[1]
    \[A]First pre-chorus
\endprechorus
\beginprechorus[2]\chordsoff
    \[A]Second pre-chorus
\endprechorus
\insertprechorus[2]       % => P2: in full, chords off as written
\insertprechorus*[1]      % => "P1:  First pre-chorus..."
```

Write it as `\beginX … \endX`; the `\begin{X}` form is refused, since the body is captured up to `\endX`.

**Instrumental.** `\begininstrumental … \endinstrumental` typesets chords only, each chord in a fixed-width box (so chord-only passages align). It is just `\newSongPartType[\chordsonly]{instrumental}{}{0}` — the **`\chordsonly`** style is reusable, so you can give any part type the same look (`solo`, a song-specific break, …) with `\newSongPartType[\chordsonly]{name}{}{0}`. The chord width defaults to `2em`; change it with:

```latex
\setchordwidth{2.5em}
```

**Chord memory across parts.** The `songs` package can memorize a part's chords and replay them in a later part with `^` markers in place of the chords (see the `songs` manual's *Replaying chords*). Each part **type** keeps its own chord memory — a repeated verse replays the verse's chords, a repeated instrumental replays the instrumental's, and so on — so an instrumental's chords never accidentally become a verse's replayed chords. When you *do* want a part to replay another type's chords, say so explicitly:

```latex
% Just this interlude replays the verse's chords:
\begininstrumental\usechords{verse}
    | ^ | ^ | ^ | ^ |
\endinstrumental

% This interlude AND every later instrumental replay the verse (one call):
\begininstrumental\copychords{verse}
    | ^ | ^ | ^ | ^ |
\endinstrumental
```

Both go *inside* a part and name the source. `\usechords{source}` replays the source's chords in that one part; `\copychords{source}` copies them into the part's own register, so that part **and every later part of the same type** replay them — one `\copychords` covers a run of identical interludes. `verse` names the shared register that plain verses use; other names are part types (`instrumental`, `bridge`, …) or any register you declare with `\newchords`.

**Multi-voice.** For two simultaneous voices on one line, use `\multivoice` inside the lyrics — the main text on top, the second voice in smaller gray type just below:

```latex
\[Am]{\multivoice{Main vocal line}{Second voice line}}
```

A right-aligned **role label** (e.g. for a duet or call-and-response) is `\role`, optionally with a second-voice label stacked below it:

```latex
\role{Soprano}            % just the label, flush right
\role{Soprano}{Alto}      % both, the second one grayed (only if multi-voice is on)
```

`\rolesoff` hides the role labels and `\roleson` brings them back. Like `\multivoiceoff`, written inside a part it lasts to the end of that part; between parts, to the end of the song; in the preamble, for the whole book.

Multi-voice can be switched per document with `\multivoiceon` / `\multivoiceoff` (the A5 camp class turns it off by default — the second voice is dropped and only the main line is kept). `\multivoiceinline` keeps the second voice on the main line instead, in parentheses and `\secondvoicestyle` — `main (second)` (`\multivoiceinlineonsmallpage` does so on A5 only, keeping A4 stacked); fragments with nothing but chords and plain spaces between them are joined into one `(…)`; anything else between them — lyrics, a measure bar, filler spacing — keeps them apart. The second voice is set at 90 % of the line it belongs to, so `\smalleronsmallpage` shrinks it along with the main text. Tunables: `\secondvoiceraise` (how far the second voice tucks up under the main line, default `2pt`), `\rolestyle`, `\secondvoicestyle` (colour and size) and `\secondvoicecolor` (the grey alone, used by the role labels, which keep their own size). Defined in `feature/hlasy.cfg`.

## Repeating the chorus

The captured chorus can be reprinted later without retyping it:

| Command | Result |
|---------|--------|
| `\insertchorus`  | Reprints the whole chorus (chords and line breaks intact). |
| `\insertchorus*` | A one-line reminder: the **first source line only**, with **chords and the second voice off**, its **repeat marks** (`\lrep~`, `\rrep`), **chords and second voices after the last word** and **trailing punctuation** (`,` `.` `;` `:` `!` `?`, or dots already there) dropped, and **`...`** appended — before a `\role` label that ends the line, which stays. A `\[chord]` written right after it leads the line in place of the line's own chords — `\insertchorus*\[\nochord]` marks a chorus sung without accompaniment (it follows `\chordsoff` like any chord). A `\rep{n}` written after that joins the same line: `\insertchorus* \rep{2}` gives `R: first line... (×2)`. |

```latex
\beginchorus
\[C]Refrén první řádek,
\[G]Refrén druhý řádek
\endchorus
...
\insertchorus     % => the full chorus again
\insertchorus*    % => "R:  Refrén první řádek..."
\insertchorus*\[\nochord]   % => the same line, N.C. above its start
```

**Setup before the text.** A second bracket runs commands inside the repeat, before its first line — where a `\chordsoff` at the top of the chorus would go, so it ends with the repeat. Leave the first bracket empty for the latest chorus:

```latex
\insertchorus[][\chordsoff]    % => the full chorus, without chords
\insertchorus[2][\chordsoff]   % => chorus 2, without chords
\insertchorus*[][\chordson]    % => the reminder line, with its chords
```

The most recently defined chorus of the song is the one repeated; a song starts with none, so a repeat never reaches back into the previous song. Put `\beginchorus` on its own line. (Defined in `songpart/refren.cfg`.)

**Extra lines after a repeat.** A chorus that sometimes ends with an extra line — the last line sung twice, a tag — needs no second copy: `\plus{line}` right after `\insertchorus`, `\insertchorus*` (after its `\[chord]` and `\rep{n}`, if any) or any `\insertX`/`\insertX*` adds that line to the repeat, marked **+** in the label style and hung left of the text, which starts at the chorus's indent. Its chords show wherever chords show — also under a reminder, which keeps its own line chordless. Several `\plus` in a row add several lines, the **+** on the first. The look-ahead skips line breaks but not a blank line, and a `\plus` anywhere else is an error.

The other way round, when the chorus as first written carries a line its repeats do not: put that line in the chorus as a `\plus{…}` line. It prints with **+** there and is left out of every `\insertchorus` / `\insertchorus*`. `\plus` lines go last — from the first one on, the rest of the part is left out. The same works in any `\beginX` … `\endX` of a repeatable part.

```latex
\beginchorus
    \[C]Refrén první řádek,
    \[G]Refrén druhý řádek
    \plus{Jen \[Am]poprvé}
\endchorus
\insertchorus   % => the two lines, without the "+" one
```

```latex
\insertchorus*\plus{Last line \[Am]again}   % => "R:  Refrén první řádek..."
                                           %    "  + Last line again" (Am above)
\insertchorus* \rep{2}
\plus{First extra \[G]line}
\plus{second extra \[D]line}
```

**Several choruses.** A song with two different choruses numbers them: `\beginchorus[1]` … `\beginchorus[2]` (or `\begin{chorus}[2]`) print as **R1:** and **R2:**, and `\insertchorus[2]` / `\insertchorus*[2]` repeat chorus 2 by number. A plain `\insertchorus` still repeats the most recent one, with its number. Numbering is opt-in: a chorus that comes back with new words is still the same chorus, so an unnumbered one stays **R:**, and writing `\beginchorus[2]` again replaces what chorus 2 repeats.

```latex
\beginchorus[1]
\[C]První refrén
\endchorus
\beginchorus[2]
\[G]Druhý refrén
\endchorus
\insertchorus*[1]   % => "R1:  První refrén..."
```

## Chords

**Czech vs. English note names.** The note names follow the song's `lang`: Czech and Slovak songs use the German/Czech system (**H** = English B, **B** = English B-flat), everything else uses English names (B, B♭). This is selected automatically by the `lang` key; the underlying switches are `\germanchords` (alias `\czechchords`) / `\englishchords`. The `key={}` field follows the same convention — see *Writing the `key`* above.

**Forcing one printed convention for the whole book.** Put one of these in the preamble to make *every* song print its chords in the same system, regardless of language:

```latex
\useenglishchords   % print all chords in English names (B, B♭)
\usegermanchords    % print all chords in German/Czech names (H, B); \useczechchords is an alias
\useautochords      % default: each song follows its own language
```

Each song's chords are still *read* in its own language — so a Czech `\[H]` is understood as B-natural and *printed* as `B` under `\useenglishchords`, while a Czech `\[B]` (B-flat) prints as `B♭`. Only the printed names change; `\selectlanguage` (hyphenation, quotes) and the index still follow each song's `lang`. The commands also work mid-document, between songs, to switch a section.

Transliterating routes every chord through the transposer, so a chord's accidental is re-spelled to whichever of ♯/♭ is preferred rather than kept as you typed it: an English `\[F#]` prints as `G♭` in a flat-preferring book. A song printed in its own convention is never touched this way — its chords are passed through verbatim.

**Sharps or flats.** `songs` decides per song, from the key it transposes into, which is why its `\prefersharps` in a preamble does not outlive the first song. To pin one spelling for a whole book:

```latex
\usesharps            % every re-spelled accidental is a sharp
\useflats             % ... or a flat
\useautoaccidentals   % default: songs chooses, per song
```

`\prefersharps` / `\preferflats` are the one-song exception, and outrank the book-wide setting. They hold for the rest of the song wherever you put them — above or below `\transpose` / `\capo` — and do not leak into the next song. None of the three affects a song whose chords are printed verbatim — there is nothing to re-spell in a chord nobody parsed.

**Capo.** `cap={n}` / `\capo{n}` either prints a *Capo n* note (default) or actually transposes the chords by `n` semitones when capo transposition is enabled (the `songs` `transposecapos` option).

**No chord.** `\[\nochord]` marks a spot where nothing is played — it prints *N.C.* Write the macro, not the letters: in `\[N.C.]` the `C` is a note name like any other, so a song with a `\transpose` prints it transposed (*N.A♯* and so on).

**Multiword chords.** A chord wider than the syllable under it hangs over the following words instead of stretching the gap, so neither `{…}` groups nor `~` are needed to keep a line tight. This is the `songs` package's `\MultiwordChords`, switched on for every song; `\SinglewordChords` right after `\beginsong[…]` turns it off for that song alone.

**Chord diagrams.** Diagram styling is tweaked (mono barre numbers; spacing above empty frets). Diagrams are drawn with the usual `songs` `\gtab`. (Capo + diagram tweaks live in `feature/akordy.cfg`.)

## Language and filtering

The `lang` key sets the `babel` language (hyphenation), the chord naming, and a per-language sort directive used by the index sorter (`songidx.lua`), so e.g. an English leading article is skipped for sorting (*The Bard's Song* prints as written, under B) while the Czech conjunction "A" isn't.

**Build variants by language.** Restrict which songs appear:

```latex
\includelangs{czech,slovak}   % keep only these languages
\excludelangs{czech,slovak}   % drop these languages
```

A song whose `lang` doesn't match is removed from the output (and not numbered), index entry included. The project build scripts expose this as `-l` / `-e`.

A song with **no `lang` key** is kept by `\excludelangs` and dropped by `\includelangs`: including asks for songs *stated* to be in a language, excluding asks for everything that is not a named one. So the two are not complements — `\includelangs{czech}` plus `\excludelangs{czech}` does not reproduce the whole book. `scripts/checksongs.py --missing lang` lists the songs this affects. (Defined in `feature/lokalizace.cfg`, which also maps `\uv{…}` to proper Czech quotes.)

## Indexes

`\insertusedchords` prints every `chr={}` diagram in the book, grouped by song and headed *Přehled akordů* (pass an optional argument for another heading). It is for a book whose page is too small to show them beside the title — `malyzpevnik` calls it before its indexes. Only songs the language filter kept are listed. Nothing is printed in a `lyric` build, or when no song in the book declares `chr`.

`\insertallchords` is the compact alternative: the same diagrams merged into one sorted chart, no song titles, duplicates removed — a book's worth of unusual chords on a single page. Sorting puts a root's plain chords before its altered ones (`C7, C9, Cmaj7, C\shrp 7b9`), and two spellings of the same name are kept apart, so three different `F6` fingerings all survive. Both commands read the same collected list, so a book can use either (or both). Either may go inside the `songs` environment or after it, but **the list only holds the songs typeset before the command**, so a chart placed ahead of the songs prints nothing and says so in a warning. For a camp songbook the neat place is the project's own `akordy.tex`, which `\makebackcover` already `\input`s — replacing the hand-written chart with `\insertallchords` needs no class change.

### Song order

A book lists its songs in the order of its title index, so they can be found by
title. Songs that belong together in another order go between `\beginkeeporder`
and `\endkeeporder`: they keep the order they are written in, and the block as a
whole sorts by its first song.

```latex
\beginkeeporder
    \input{Ayreon/DaySixChildhood}
    \input{Ayreon/DaySevenHope}
\endkeeporder
```

The two commands print nothing and open no group; `scripts/checkorder.py` and the
Zpěvníkář app's Sort read them.

Two indexes are registered: **`obsah`** (by title) and **`obsahAutor`** (by author). The author index lists each author followed by their song titles (`Author --> Title`), with section headings per author. Classes typeset them via `\showindex`/`\insertindex` (see below). Defined in `feature/obsah.cfg`.

## Transposing a song for one book

A book can move a song to another key without touching the song file. The line goes directly above the song's `\input` and applies to that one song:

```latex
\transposesong{-2}
\input{Toto/Africa}             % sounds 2 semitones lower, chords re-shaped
\transposesong[key=Hm]{2}
\input{Kabat/Colorado}          % ... with the target key named, for spelling
\transposesong{0}
\input{Nirvana/ComeAsYouAre}    % no-op: the song stays as written
```

`N` is the number of semitones the song should **sound** higher (−11 to 11; negative is lower). It adds to whatever `\transpose` the song already has, and `N = 0` does nothing at all.

The song gets new chord shapes, through `songs`' own `\transpose`; its capo stays where the song puts it. Moving the capo instead means changing the song's `cap`, in every book. What follows the chords:

- **LilyPond scores** are transposed by the same `N`, chord names included. A tab note whose string would need a negative fret moves to another string (LilyPond's own choice), so a riff transposed down can change its fingering. Tin whistle scores (those that `\include "tinwhistle.ily"`) are never transposed — their fingerings are for one whistle — and say so in a warning.
- **`chr` diagrams** are left out, beside the title and in `\insertusedchords`/`\insertallchords`: a diagram fingers the old shape. An inline `\gtab` in the song prints just the transposed name, as `songs` does under any `\transpose`.
- **Sharps or flats** follow the key the printed shapes are in: the target key (`key=`, or else the song's own `key` moved by `N`) less its `cap` and any uniform `tun` detuning. Sharp keys get sharps, flat keys flats; where both are usual (F♯/G♭ major, D♯/E♭ minor) a `key=` written with `\shrp` or `\flt` decides when the shapes are in that very key. This outranks a `\prefersharps`/`\preferflats` in the song, which was chosen for the old key. A song with no usable `key` keeps `songs`' choice from its first chord.

**Under `transposecapos`** the capo is a transposition too, so the shapes a song prints move by its capo as well, without any `\transposesong`. Its LilyPond scores follow, by the capo in effect where the score stands plus any `N`, and its `chr` diagrams are left out, as above. That is how a book is printed *without capo*: every chord at sounding pitch.

`key=` is the song's new sounding key, written as a song's `key` is (song's naming, `\shrp`/`\flt`). Besides spelling, it replaces the song's `key` value for anything that reads it. The commands are the Zpěvníkář app's: it computes `N` from each song's `key` and the book's target key.

## Large vs. small paper

The boolean `\iflargepaper` (true in the A4 class, false in the A5 booklet) drives a few responsive helpers, so the same song source works on both sizes:

| Command / env | Effect |
|---------------|--------|
| `\smalleronsmallpage[frac]` | Shrinks its line on small paper only (default factor `0.5`). The A5 body is already 9 pt, so the bare form gives 8 pt — see [the A5 body size](docs/internals.md#the-a5-body-size). |
| `\chordsoffonsmallpage` | Inside a part: keeps its chords on large paper, drops them on small. |
| `\strummingon`, `\strummingoff`, `\strummingononsmallpage`, `\strummingoffonsmallpage` | Strumming patterns shown or hidden, scoped; on by default. See [Strumming patterns](#strumming-patterns-strum-str). |
| `\hideonlargepaper` | At the top of a chorus: on large paper the chorus is not printed (neither by `\insertchorus`), but `\insertchorus*` reminders still are — for a chorus a LilyPond score already shows with its words. |
| `\multivoiceinlineonsmallpage` | Second voice inline, `main (second)`, on small paper only; large paper keeps it stacked. |
| `\begin{narrowonlargepaper} … \end{...}` | On large paper, sets the content in a narrower (80 %) column; full width otherwise. |
| `\narrowtextnote{…}` | A `\textnote` wrapped in `narrowonlargepaper`. |
| `\narrowlilypondfile{…}` | A `\lilypondfile` wrapped in `narrowonlargepaper`. |

### Which songs fit which paper

Fitting A4 is not fitting A5, and the helpers above are how a song is tightened
until it does. The A5 body is set one step below A4 to begin with (9 pt against
10 pt), so most songs need no lever at all and the book reads at one size;
`\smalleronsmallpage` is for the few that still overflow, and takes them to
8 pt. Reach for `\chordsoffonsmallpage` before `\smalleronsmallpage`:
a part that reprints chords an earlier part already showed costs a chord line
above every lyric line, and dropping those buys back about as much room as a
whole font step without making anything harder to read.

The `pap={}` key records the outcome: `pap={a4,a5}` means the song has been
checked to fit **one page** of each, and `pap={a5x2}` that it
fits **two facing A5 pages** — a spread, which the two-sided A5 classes lay a
two-page song on so that it is played without a page turn. Every size a song is
known to fit is written down, so no key means none of them — whether the song is
too long for any page or nobody has measured it yet.

There is no `a4x2`: `velkyzpevnik` is one-sided, so it cannot promise the second
page of a song faces the first. The `x2` mark is written by hand — a song that
measures two pages may be one meant for a spread or one nobody has tightened
yet, which is a reading of the song rather than of the page.

No class declares which paper it is: `\zub@papername` is read off
`\paperwidth`/`\paperheight` at `\begin{document}` and matched against the
`\zub@paperis` lines in `zubuvzpevnik.sty`, so it always agrees with the paper
option the class handed `\LoadClass`. Teaching the package a new size is one
`\zub@paperis` line; a page size it does not know warns once and skips the
per-song check.

A song whose `pap` does not list the paper being typeset raises a package
warning while the book builds, with no opt-out — so an A5 build lists the songs
nobody has checked at that size.

The build also checks the claim against itself: a song marked for **one** page
that actually came out on two warns as well, naming both numbers. That one reads
the pages the song really landed on out of the `.aux`, so it needs the second
LuaLaTeX pass every project build already runs — a fresh build is silent on the
first pass and warns on the next. It is what catches a song that was tightened
onto one page once and has since grown.

`scripts/checkpaper.py` reports the flags, `--measure a5` re-derives them by
actually typesetting every song — a song with a line too wide for the column
does not count as fitting — and `--layout` builds the books and checks that the
two pages of a spread song really came out facing; see
[docs/tools.md](docs/tools.md#checkpaperpy--paper-fit).

## Customization hooks

Set these (usually in a class or the preamble) to restyle without touching the package:

| Hook | Controls |
|------|----------|
| `\zub@lyricfont` | Lyric font (default `\ttfamily`). |
| `\zub@printchord` | Chord font. |
| `\zub@stitlefont` | Song-title font. |
| `\zub@meterfont` | Meter font. |
| `\setchordwidth{…}` | Fixed chord width in `instrumental`. |
| `\zub@strumslot`, `\zub@strumgap` | Width of one stroke and the gap after a bar in `\strum` (default `.7em`, `.45em`). |
| `\zub@strumD`, `\zub@strumU`, `\zub@strumx`, `\zub@strumskip` | The glyphs for `D`, `U`, `x` and `-` in `\strum` (default ↓ ↑ × · from the text font). |
| `\bindingleaf[content]` | One blank leaf (two pages); `malyzpevnik` only. The hand-bound case is glued to the outer side of the leaf at each end, so that side carries nothing. The optional content goes on the leaf's first page, which is the visible face only on the back leaf — that is where the imprint goes — see [the hardback book](docs/internals.md#the-hardback-book-signatures-instead-of-one-booklet). |
| `\secondvoiceraise` | Second-voice vertical tuck (multi-voice). |
| `\rolestyle`, `\secondvoicestyle` | Fonts/colors for role labels and the second voice. |

Fonts out of the box: Open Sans for text, Roboto Mono for lyrics and chords, FreeSans for Hebrew.

## LilyPond sheet music

Embed engraved sheet music with `lyluatex`'s `\lilypondfile{…}` (or `\narrowlilypondfile{…}`). Song fragments `\include "zubuvzpevnik.ily"` by bare name: `zubuvzpevnik.sty` adds this package's `lilypond/` directory to lyluatex's include path (locating it via kpse), so it works whether the package is on `TEXINPUTS` or installed in `~/texmf` — no copying required. The shared includes are `zubuvzpevnik.ily` and `tinwhistle.ily`.

A score is hidden wherever chords are off (a `\chordsoff` between parts, or a lyrics-only book). If it carries lyrics the song needs, repeat them for that case with `songs`' `\ifchorded`, which nests like `\iflargepaper`:

```latex
\lilypondfile{REM/LosingMyReligionBridge.ly}
\ifchorded\else
    \beginbridge
        But that was just a dream, that was just a dream.
    \endbridge
\fi
```

## Document classes

### velkyzpevnik.cls

The big **A4** songbook, based on `article`. Adds:

- `\makefrontcover{image}` — a title page with the document `\title`/`\author` over the given cover image.
- `\insertindex` — a two-column table of contents built from both indexes (`obsah` and `obsahAutor`).
- Song metadata is shown in a box beside the title (large-paper layout).

### malyzpevnik.cls

The **A5** songbook meant to be bound by hand as a hardback, based on `book`
(two-sided). It shares its whole body — geometry, song fonts, spacing,
multi-voice off — with `taborovyzpevnik` through `a5layout.cfg`, so a song
marked `pap={a4,a5}` fits both. What differs is everything around the songs:

- `\maketitlepage` — the first page *inside* the book (there is no printed
  case), with the document `\title`; `\maketitlepage[image]` prints an image
  under it.
- `\makeimprint` — the imprint (*tiráž*): title, `\author`, `\date` as the
  edition and a note on how it was typeset, in small type at the foot.
  `\bindingleaf[\makeimprint]` puts it on the visible face of the back leaf,
  so it costs no page. `\imprintnote{…}` before it adds a line of your own.
- `\insertindex` — both indexes, one column, meant to be called at the **end**.
- `\padbookpages[n]` — pad with blank pages up to a multiple of `n` (default 4)
  so the last sheet of paper is complete; `scripts/makebook.sh` cuts the
  signatures out afterwards.
- Page numbers are one arabic sequence from the title page to the last page,
  with the folio suppressed on the title page only. Nothing restarts the
  counter, which is why the indexes have to come last — see
  [docs/internals.md](docs/internals.md#the-hardback-book-signatures-instead-of-one-booklet).

### taborovyzpevnik.cls

The small **A5** camp songbook, based on `book` (two-sided, half-line spacing, multi-voice off). Adds:

- `\campyear` — the year shown on the covers; defaults to the build year, so pin it per book with `\renewcommand{\campyear}{2025}` to keep old songbooks reproducible.
- `\makefrontcover` — generated cover: big *Zpěvník*, the troop emblem, the `\title` and `\campyear` (year in the footer corner).
- `\makefrontcover[cover.pdf]` — use a hand-made cover PDF instead (its first page replaces the generated title page; the 2025 book uses one for its tengwar title).
- `\makebackcover[note]` — inside back cover with a chord overview (`akordy`) and credits; the optional `note` is printed above the credit line.
- `\padbookletpages[n]` — pad with blank pages up to a multiple of `n` (default 4) so `scripts/makebooklet.sh` can impose it as a printable booklet.

The generated cover uses the SKAUT Bold and TheMix C5 fonts (Junák visual style; not in the repo). They are optional: without them the cover falls back to the text font and warns, so the book still builds. See [docs/building.md](docs/building.md#cover-fonts).

## Package / class options

Options on `\documentclass[…]{velkyzpevnik}` (or `malyzpevnik`/`taborovyzpevnik`) are passed through to `songs`. The ones the projects use:

| Option | Effect |
|--------|--------|
| `chorded` / `lyric` | Show / hide chords. |
| `onesongcolumn` / `twosongcolumns` | One or two song columns per page. |
| `noshading` | No background shading or chorus bar. |
| `transposecapos` | `\capo{n}` transposes instead of printing a note. |

Any other `songs` option works too — see the `songs` manual.

## Source layout

Why any of it is written the way it is — the `songs` patches, the chord
registers, the chorus capture — is in [docs/internals.md](docs/internals.md).

```
zubuvzpevnik/
├── zubuvzpevnik.sty        # loads songs, fonts, layout, then imports the below
├── velkyzpevnik.cls        # A4 class
├── malyzpevnik.cls         # A5 class, hand-bound hardback
├── taborovyzpevnik.cls     # A5 class, camp booklet
├── a5layout.cfg            # the A5 body both A5 classes share
├── feature/                # cross-cutting features
│  ├── lokalizace.cfg       #   language, H/B chords, filtering, Czech quotes, index sort
│  ├── obsah.cfg            #   index registration + formatting
│  ├── metadata.cfg         #   song metadata keys + the prelude box
│  ├── akordy.cfg           #   capo + chord-diagram styling
│  ├── hlasy.cfg            #   multi-voice (\multivoice, \role)
│  └── transpozice.cfg      #   per-book song transposition (\transposesong)
├── songpart/               # structural song sections
│  ├── sloka.cfg            #   verse + \newSongPartType (bridge/prechorus/intro/outro)
│  ├── refren.cfg           #   chorus + \insertchorus / \insertchorus*
│  └── instrumental.cfg     #   chords-only part
└── lilypond/               # shared LilyPond includes (zubuvzpevnik.ily, tinwhistle.ily)
```
