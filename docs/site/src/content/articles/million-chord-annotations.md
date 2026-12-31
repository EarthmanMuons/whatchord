---
cardDescription:
  "WhatChord had names for 98.85% of the chord annotations we checked. Four
  labels accounted for most of the rest."
cta:
  action:
    external: true
    href: "https://github.com/EarthmanMuons/whatchord/blob/main/research/choco-chord-coverage.md"
    label: "Open the full details"
    variant: "primary"
  description:
    "The longer write-up includes the extraction method, source paths,
    reproduction commands, and additional unsupported-label details."
  secondary:
    href: "/try"
    label: "Try identifying chords in your browser"
    lead: "Curious how it names them?"
  title: "Read the research note."
decks:
  - "In May 2026, we compared WhatChord’s chord vocabulary with 1,097,701
    annotations from a public corpus called ChoCo. The app had names for 98.85%
    of them. What interested us most was what it couldn’t name."
description:
  "We compared WhatChord’s chord vocabulary with 1,097,701 chord annotations
  from the public ChoCo corpus. What it could name, what it couldn’t, and what
  we did next."
group: "technical"
indexOrder: 9
related:
  - "why-chord-naming-is-hard"
  - "chord-recognition-algorithm"
  - "measuring-how-wrong-we-are"
snapshot:
  month: "2026-05"
  note:
    'These figures are from May 2026 and have not been rerun. WhatChord has
    since added a few names. A root and fifth with one of them doubled is now a
    power chord, and a seventh chord played without its third can be marked that
    way. <a href="chord-recognition-algorithm.html">Building a Real-Time Chord
    Recognizer</a> lists the current chord types.'
socialDescription:
  "WhatChord had names for 98.85% of the chord annotations we checked. Four
  labels accounted for most of the rest."
socialTitle: "What We Learned From 1 Million Chord Annotations"
tag: "Chord data"
title: "What We Learned From 1 Million Chord Annotations"
---

## What we wanted to know

A chord recognizer has to decide which chords deserve a name. Should a bare
fifth be treated as a chord, or as an interval? Which altered colors deserve
first-class names? Is it better to add more exotic templates, or to improve the
ranking and spelling of the common ones?

Those questions cannot be answered by counting possible
[pitch-class sets](<https://en.wikipedia.org/wiki/Set_theory_(music)>). There
are only 4,096 possible sets in
[12-tone equal temperament](https://en.wikipedia.org/wiki/12_equal_temperament)
(12-TET), but most of them are not useful chord names. The more relevant
question is what chord labels musicians, transcribers, and datasets actually use
when describing real music.

## The data source

The comparison used [ChoCo](https://github.com/smashub/choco), a large
linked-data chord corpus that gathers annotations from many existing datasets
and formats. It includes material derived from sources such as Isophonics, RWC
Pop, Weimar Jazz, USPop2002, Wikifonia, iReal Pro, and others.

That mix makes it a broad sample of how chord symbols are written for real
music. It does not predict what someone will play into a MIDI keyboard, and it
does not measure live recognition accuracy.

The analysis looked at converted [JAMS](https://github.com/marl/jams) (JSON
Annotated Music Specification) files from ChoCo and extracted
[Harte-style](https://ismir2005.ismir.net/proceedings/1080.pdf) chord labels
such as `C:maj`, `D:min7`, `G:7(b9)`, and `F#:hdim7`. Then it removed the root
from each label, so C major, E-flat major, and F-sharp major all count as the
same chord body: major.

## The headline result

After excluding labels for no chord, unknown harmony, and empty values, the data
contained 1,097,701 chord observations. Those observations collapsed to 350
distinct chord bodies after root removal.

<table class="article-table">
  <thead>
    <tr>
      <th>Measure</th>
      <th>Count</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td>JAMS files scanned</td>
      <td class="mono">16,249</td>
    </tr>
    <tr>
      <td>Chord observations</td>
      <td class="mono">1,097,701</td>
    </tr>
    <tr>
      <td>Distinct full chord labels</td>
      <td class="mono">4,798</td>
    </tr>
    <tr>
      <td>Distinct chord bodies after root removal</td>
      <td class="mono">350</td>
    </tr>
  </tbody>
</table>

We compared those with the templates and extension handling WhatChord had at the
time:

<table class="article-table">
  <thead>
    <tr>
      <th>Coverage basis</th>
      <th>Supported</th>
      <th>Unsupported</th>
      <th>Coverage</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td>Observations</td>
      <td class="mono">1,085,031</td>
      <td class="mono">12,670</td>
      <td class="mono">98.85%</td>
    </tr>
  </tbody>
</table>

So most of the chord language in this large mixed corpus was already inside
WhatChord's recognition vocabulary.

<div class="callout">
  <p>
    That 98.85% means WhatChord had a way to write those chord labels. We
    didn’t replay the music through the app or measure how often it would
    choose the same name, and we did not train the app on ChoCo.
  </p>
</div>

## The common chords were the expected ones

Major, dominant seventh, minor, minor seventh, major seventh, diminished, sixth,
ninth, and altered dominant chords all appeared near the top. A practical
recognizer has to handle those families well.

<table class="article-table">
  <thead>
    <tr>
      <th>Chord body</th>
      <th>Observations</th>
      <th>WhatChord status</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td class="mono">maj</td>
      <td class="mono">375,189</td>
      <td>supported</td>
    </tr>
    <tr>
      <td class="mono">7</td>
      <td class="mono">169,546</td>
      <td>supported</td>
    </tr>
    <tr>
      <td class="mono">min</td>
      <td class="mono">123,885</td>
      <td>supported</td>
    </tr>
    <tr>
      <td class="mono">min7</td>
      <td class="mono">71,362</td>
      <td>supported</td>
    </tr>
    <tr>
      <td class="mono">maj7</td>
      <td class="mono">40,493</td>
      <td>supported</td>
    </tr>
    <tr>
      <td class="mono">dim</td>
      <td class="mono">24,612</td>
      <td>supported</td>
    </tr>
    <tr>
      <td class="mono">9</td>
      <td class="mono">15,367</td>
      <td>supported</td>
    </tr>
    <tr>
      <td class="mono">7(b9)</td>
      <td class="mono">6,131</td>
      <td>supported</td>
    </tr>
  </tbody>
</table>

Every label we add affects ranking. With too many rare templates, the app can
become worse at naming common voicings, especially when
[several chord readings share the same notes](why-chord-naming-is-hard.html).

## What was missing

Just four labels accounted for 70.5% of the observations WhatChord couldn’t
name. Almost half were a single label, `(*3,*5)`, which means that both the
third and the fifth were left out. Those labels are meaningful in a corpus, but
they do not necessarily make good live chord names.

<table class="article-table">
  <thead>
    <tr>
      <th>Unsupported body</th>
      <th>Observations</th>
      <th>What it describes</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td class="mono">(*3,*5)</td>
      <td class="mono">6,008</td>
      <td>omitted third and fifth</td>
    </tr>
    <tr>
      <td class="mono">(*3,5)</td>
      <td class="mono">1,595</td>
      <td>fifth-only sonority</td>
    </tr>
    <tr>
      <td class="mono">(5)</td>
      <td class="mono">710</td>
      <td>fifth-only sonority</td>
    </tr>
    <tr>
      <td class="mono">(1,*3,*5)</td>
      <td class="mono">623</td>
      <td>root-only sonority</td>
    </tr>
  </tbody>
</table>

This supports an existing WhatChord design choice: dyads are reported as
intervals rather than promoted into chord templates. WhatChord previously
supported a power-fifth chord label, but that made ranking worse for a
piano-focused app. Nothing in the corpus argued for bringing it back as it was.

The first unsupported labels that looked more like candidate chord qualities
were minor sharp-five forms. They are real, but much rarer than the common chord
families that dominate the corpus.

## What this means for WhatChord

Adding many more chord templates did not look like the best next step. At the
time, we came away with three priorities:

- Keep improving ranking for common ambiguous voicings, because those are the
  cases players will hit most often.
- Keep improving spelling and explanations, because the same recognized chord
  can be more or less useful depending on whether the symbol matches musical
  convention.
- Track rare but real chord families, such as minor sharp-five, without letting
  them disrupt the common cases.

## What the numbers do not prove

A chord label counts as covered if WhatChord has a way to name it. That does not
prove every voicing from the source material would rank the same way in the app.

Weighting the labels by how long each one lasts gives almost the same coverage,
98.81%, but ChoCo times its audio sources in seconds and its scores in measures
and beats, so treat that figure as a rough check.

The source material mixes audio annotations, score-derived annotations, lead
sheets, and converted symbolic formats. That breadth is useful, but it also
means some labels encode conventions from their original source rather than
universal chord-symbol practice.

We treat the corpus as a reality check on which chords people write down. It
does not decide how the app should name them.
