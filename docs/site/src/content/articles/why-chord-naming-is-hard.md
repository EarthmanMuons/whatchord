---
cardDescription:
  "The same piano keys can have several chord names. How WhatChord decides which
  one to show, and when it shows you the others."
cta:
  description: "Free for iOS and Android, with no ads. It works offline."
  secondary:
    href: "/try"
    label: "Try identifying chords in your browser"
    lead: "Prefer not to install?"
  storeBadges: true
  title: "Try it on your own keyboard."
decks:
  - "The same four piano keys can spell several different chords. How do you
    decide which name to show?"
description:
  "Why the same notes can have several chord names, with playable examples of
  inversions, extensions, altered chords, and spelling, and how WhatChord
  chooses between them."
featuredDescription:
  "The same piano keys can have several chord names. How WhatChord decides which
  one to show, and when it shows you the others."
featuredOrder: 0
group: "musicians"
indexOrder: 0
related:
  - "chord-naming"
  - "chord-symbols"
  - "scale-degrees"
socialDescription:
  "The same piano keys can have several chord names. How WhatChord decides which
  one to show, and when it shows you the others."
socialTitle: "Why Chord Naming Is Harder Than It Looks"
tag: "For musicians"
title: "Why Chord Naming Is Harder Than It Looks"
---

## Two names for one chord

Play <span class="notes">C-E-G-A</span> on a piano. You’ve just played
<span class="chord">C6</span>. You’ve also played
<span class="chord">Am7/C</span>, an A minor 7th chord with C in the bass.

If you’re writing software that names chords, which one do you put on the
screen? A table can tell you which names fit a set of notes. It can’t always
tell you which one a musician would choose. Musicians decide from context,
convention, and a feel for
[voice leading](https://en.wikipedia.org/wiki/Voice_leading), and WhatChord has
to make the same kind of choice from the notes it receives and the key.

## The same notes, different chords

Play the notes <span class="notes">C-E♭-G♭-A</span> together and you have a
[fully diminished 7th chord](https://en.wikipedia.org/wiki/Diminished_seventh_chord):
four notes, each a minor third from the next. These chords are symmetrical. They
divide the octave into four equal parts, so any of the four notes can be the
root:

<ul class="chord-names">
  <li><span class="chord">Cdim7</span> <span class="notes">C-E♭-G♭-B𝄫</span></li>
  <li><span class="chord">Adim7/C</span> <span class="notes">A-C-E♭-G♭</span></li>
  <li><span class="chord">D♯dim7/C</span> <span class="notes">D♯-F♯-A-C</span></li>
  <li><span class="chord">F♯dim7/C</span> <span class="notes">F♯-A-C-E♭</span></li>
</ul>

Without tonal context, none of the four is more correct than the others. A
musician would choose by the key, the chord that came before, the note in the
bass, and where the progression is heading.

WhatChord starts from the bass. It shows the name whose root is the lowest note,
which needs no slash, and lists the others as alternatives. The key helps decide
how those are ordered and spelled. With C in the bass and the key set to G
minor, the first alternative is <span class="chord">F♯dim7/C</span>, because F♯
is the leading tone of that key.

## Inversions: the bass note changes everything

When the third is in the bass instead of the root, a major chord carries a
different weight than it does in root position. When the fifth is in the bass,
the same pitch classes can sound stable in one progression and transitional in
another, depending on the surrounding music.

Classical theory calls these first and second inversion. Jazz and pop use slash
notation: <span class="chord">C/E</span> (C major with E in the bass),
<span class="chord">C/G</span> (C major with G in the bass). Either way, the
bass note affects the name.

WhatChord gives every possible name an
[explanation cost](chord-recognition-algorithm.html#template-pricing), where
lower is better. The lowest note is treated as the bass and priced separately
from the notes above it. A chord with its root in the bass costs less than the
same chord with a slash, because root position is the more common reading.

The lowest cost usually wins. When two names are close, the key can change their
order. <span class="notes">C-E-G-A</span> with C in the bass is a close call. In
C major, WhatChord shows <span class="chord">C6</span>, because the root is in
the bass and no slash is needed, and lists <span class="chord">Am7/C</span> as
an alternative. In G major it shows <span class="chord">Am7/C</span> first,
because Am7 is the ii chord of that key.

## Extensions: when does an extra note become part of the chord?

A triad has three notes. A 7th chord has four. Jazz pianists regularly play
voicings with five, six, or even seven distinct pitch classes and still call
each one a single chord.

In common chord-symbol practice, extensions are named as part of a stack: 7, 9,
11, 13. A major 9th chord (<span class="chord" >Cmaj9</span >) normally implies
the major 7th as well. By contrast, <span class="chord">Cadd9</span> skips the
7th entirely and adds the 9th on top of a basic triad. They are different sounds
with different names, even though both contain
<span class="notes">C-E-G-D</span>.

WhatChord follows that distinction. When the 7th is sounding, a 9, 11, or 13 is
named as an extension even if the ones below it are missing, because players
often leave those out. Without the 7th, a 9 or 11 becomes an added tone, add9 or
add11, and a 13 usually makes a 6th chord. The
[Chord Symbol Guide](chord-symbols.html#extensions-vs-added-tones) covers the
details.

## Altered dominants

Dominant 7th chords such as <span class="chord">G7</span>,
<span class="chord">C7</span>, and <span class="chord">F7</span> create tension
that wants to resolve, and jazz musicians have built a large vocabulary of
extensions and alterations on top of them.

The "[altered scale](https://en.wikipedia.org/wiki/Altered_scale)," the seventh
mode of melodic minor, provides a vocabulary of alterations that can be stacked
on a dominant chord: flat 9, sharp 9, sharp 11 or flat 5, and flat 13 or
sharp 5. A heavily altered dominant might look like
<span class="chord">G7(♯9,♯11,♭13)</span>: G plus its major 3rd (B), 5th (D),
and minor 7th (F), and then three altered extensions. That is seven different
notes in one chord.

The dominant 7th sharp-nine chord is often called the
"[Hendrix chord](https://en.wikipedia.org/wiki/Dominant_seventh_sharp_ninth_chord)"
for its prominent use in "Purple Haze," where it appears as
<span class="chord">E7♯9</span>. Building one on G, the notes are
<span class="notes">G-B-D-F-A♯</span>. That A♯ is the same piano key as B♭, but
the chord role is different: it is the raised 9th above G. A simple recognizer
might call the same keys a minor chord with a strange extra note. WhatChord
treats the major 3rd and flat 7th as the core of the chord, reads the A♯ as an
alteration, and reports <span class="chord">G7♯9</span>.

### Upper-structure voicings

Experienced jazz pianists often build dominant chord voicings using an "upper
structure" technique: the left hand plays the shell tones (usually the 3rd and
flat 7th of the dominant, often with a bass root supplied nearby), and the right
hand plays what sounds like a separate chord, often a simple triad built on
another [scale degree](scale-degrees.html). In these cases, WhatChord builds the
name on the dominant shell instead of treating the upper notes as a separate
chord. If the bass is itself a color tone, such as the ♯11, the result is kept
in the dominant family rather than being treated as an unrelated root change.

## Enharmonic spelling

C♯ and D♭ are the same key on a piano. They are the same MIDI note number, but
they mean different things.

In the key of E major, the pitch C♯ is the sixth degree of the scale. Writing
that same piano key as D♭ would give the right sound but the wrong scale degree.
In the key of A♭ major, the same piano key is D♭, the fourth degree of the
scale.

Chord symbols follow the same logic. A dominant 7th built on G spells its minor
7th as F (two semitones below the octave), never E♯. A diminished 7th on B
spells its top note as A♭, the diminished 7th above B, not G♯, even though they
are identical pitches.

The app uses both the key signature and the identified chord root to determine
enharmonic spelling. When you have set the key signature to three flats (E♭
major or C minor), it will favor flat spellings for chord tones and extensions
throughout. When it identifies a dominant 7th on G, it spells the 7th as F
regardless of key context, because that is what the chord quality demands. The
aim is the spelling a copyist would write.

## When more than one name fits

Some voicings have more than one valid name, and the choice depends on where the
harmony is going. The first chord in this article might be C6 at the end of a
phrase in C major, or Am7 at the start of a
[ii-V-I](https://en.wikipedia.org/wiki/Ii%E2%80%93V%E2%80%93I_progression) in G
major. The notes alone can’t tell you which.

The notes <span class="notes">B-D-F-A</span> are another example. They can be
<span class="chord">Bm7(♭5)</span> or <span class="chord">Dm6/B</span>, and
WhatChord sees only a small difference in cost between the two.

When costs are that close, the app shows the highest-ranked reading as the chord
name and lists the others below it. You get the likeliest name right away, and
you can see that another one is possible.

## Where WhatChord fits

WhatChord tries to make the judgment a good player would make first, and to show
the alternatives when the notes support more than one name.

It follows the key from the chords you have been playing and reads each new
chord against it, so a change of key can change the names that come after it.
Ensemble mode covers another kind of context, naming the chord a pianist means
when a bassist is playing the root. WhatChord can’t yet follow individual
melodic lines through time, so a melody note held over a chord can still pull
the name toward something more elaborate than you meant.

[Building a Real-Time Chord Recognizer](chord-recognition-algorithm.html)
explains how the costs and ranking work.
