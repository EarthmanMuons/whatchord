# Chord font tooling

Chord symbols are set in Sofia Sans Condensed. This folder contains the script
that trims the upstream variable font to Latin characters, the arrow for
intervals, and weights 400 to 700, which keeps the bundled copy to about 60 KB.
It also raises the arrow so it lines up with the larger letters beside it, and
uses the font's own capital-height parentheses in place of the lower ones meant
for lowercase text.

```sh
mise run chord-font:build
```

The script downloads the upstream font on first run and keeps it in this folder,
where git ignores it. It writes `../../assets/fonts/SofiaSansCondensed.ttf`. The
font is credited in `../../NOTICE.md` with its license.

The font has no `♭`, `♮`, or `♯`, so those come from WhatChord Symbols along
with the chord quality marks. See `ChordSymbolText` in the app.
