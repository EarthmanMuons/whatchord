---
cardDescription:
  "Set the key and playing mode, enter notes by hand, and find out why a chord
  got a name you did not expect."
cta:
  action:
    href: "/try"
    label: "Try it in your browser"
    variant: "primary"
  description:
    "Enter the same notes, then change the key or playing mode and watch the
    name change."
  title: "See what the key does to a name."
decks:
  - "The same notes can have more than one correct name. WhatChord picks the
    likeliest one from a combination of what you play, the key you are in, and
    whether someone else is covering the bass."
description:
  "How to get the chord names you expect from WhatChord: setting the key,
  automatic key detection, Solo and Ensemble modes, manual note entry, and what
  to check when a name looks wrong."
group: "using"
indexOrder: 1
related:
  - "connect-midi-keyboard"
  - "settings-and-symbols"
  - "why-chord-naming-is-hard"
socialDescription:
  "Set the key and playing mode in WhatChord, and find out why a chord got a
  name you did not expect."
socialTitle: "Get Better Results from WhatChord"
tag: "How-To"
title: "Get Better Results from WhatChord"
---

## Know What the Key Does

The key affects two parts of a chord name:

- **Spelling.** The notes <span class="notes">D♭-F-A♭</span> are named
  <span class="chord">D♭</span> in D♭ major and <span class="chord">C♯</span> in
  E major.
- **Close calls.** The notes <span class="notes">C-E-G-A</span>, with C in the
  bass, are named <span class="chord">C6</span> in C major and
  <span class="chord">Am7/C</span> in G major.

The bar above the keyboard shows the key at its left. Until WhatChord finds one,
it says **No key yet** and names chords as it would in C major.

## Let WhatChord Find the Key

With **Auto** on, WhatChord works out the key from the chords you play. It is on
unless you have chosen a key yourself. To turn it back on, tap the key button
and switch from **Manual** to **Auto**.

- **Give it a few chords.** One chord fits many keys, so it waits for enough
  evidence. Single notes and two-note intervals do not count.
- **Expect it to forget.** After about two minutes without a chord, it starts
  fresh.
- **Use a connected keyboard.** Notes entered by hand do not count, because they
  are often unrelated chords.

If the key changes too often or too slowly, open **Settings** and find **Key
Detection**:

- **Stable** holds the song's key through brief detours.
- **Balanced** follows key changes within a few chords. This is the default.
- **Reactive** closely tracks wherever the music is centered right now.

If you already know the key, setting it yourself is still the surest choice.

## Set the Key Yourself

Tap the key button, switch to **Manual**, and choose your key. Do this if you
enter notes by hand, too. Your choice always wins, and it stays set until you
change it or turn Auto back on.

## Tell It Who Has the Bass

**Playing Mode**, in Settings, decides whether WhatChord may name a chord whose
root you are not playing.

- **Solo** names chords from exactly the notes you play. Use it when you are
  playing alone.
- **Ensemble** assumes a bassist may be covering the root. Use it when you play
  rootless voicings with a band or a backing track.

For example, <span class="notes">E-G-B-D</span> is
<span class="chord">Em7</span> in Solo and a rootless
<span class="chord" data-rootless="52 55 59 62">Cmaj9</span> in Ensemble.

<div class="callout">
  <p>
    <strong>Plain triads getting strange names?</strong> Check that Ensemble is
    not still on. In C major, it reads <span class="notes">C-E-G</span> as a rootless
    <span class="chord" data-rootless="48 52 55">Am7</span>. While Ensemble is on, a small group icon
    appears beside the key button. Tap it to change the mode.
  </p>
</div>

## Enter Notes by Hand

To look up a chord without a keyboard, tap **Enter notes** and then the notes.
**Tap the lowest note first**, because WhatChord treats it as the bass.

Playing your connected keyboard closes the note buttons. Chords you enter by
hand do not affect automatic key detection.

## When a Name Looks Wrong

1. **Look at the notes shown.** An extra note often comes from a brushed key or
   the sustain pedal holding on to the previous chord.
2. **Check the key.** A wrong key can change the spelling or tip a close call.
3. **Check the playing mode**, especially if the name is marked "rootless".
4. **Check the lowest note.** WhatChord adds a slash when the bass is not the
   root, so <span class="chord">C/E</span> is still a C chord.
5. **Look at the alternatives.** The name you expected may be listed after "or".
   Tap **Why** to see why the top one was chosen.

Sometimes both names are right.
[Why Chord Naming Is Harder Than It Looks](why-chord-naming-is-hard.html)
explains how that happens, and the [Chord Symbol Guide](chord-symbols.html)
covers what each symbol means.

If you still think it is a mistake, please tell us. Tap **Why**, then **Analysis
details**. Copy the details, then tap **Report Issue**. The details include the
notes, key, and playing mode, so we can reproduce exactly what you saw.
