# 2026-12-24: The display follows presses; the settled chord is only spoken

**Goal.** Revisit the gated display (logs 2026-07-28-06 and -07) after living
with it. The habituation that log 2026-07-28-09 hoped for did not come: the 200
ms wait still felt late at the piano, and an app review complained of latency.

**What happened.** One gate had been serving two needs. They are now separate:

- `settledChordProvider` is the old gate, unchanged. It decides what a screen
  reader is given. History and key detection run the same rule on their own
  segmenter and are untouched.
- `displayedChordProvider` drives the screen and everything that must agree with
  it: the card, the alternatives, the implied root, and the ranking details. A
  press shows after 25 ms, enough to group the notes of one chord. A release
  waits 200 ms, because letting go unevenly spells chords nobody meant.
- A release within 200 ms of a press counts as part of the press. In legato and
  pedaled playing the old notes often lift just after the new chord lands, and
  waiting there would delay the correct name.

This is not the `gated-live` variant rejected in log 2026-07-28-07. That one
showed a chord immediately only when nothing was active, and it did not tell
presses from releases.

**Not measured.** The flicker this readmits has no number. The fixtures the
simulator reads were no longer on disk, so the choice was made by playing both
timings side by side in a profile build. The simulator's `raw` row (flicker
share 0.466 on classical) is the reference for a fully immediate display.

**Decisions.**

- Ship the split. It supersedes decisions 2 and 4 of log 2026-07-28-06 for the
  screen; they stand for what is spoken.
- If passing names prove distracting, regenerate the fixtures and price the
  press and release windows separately before changing either.
