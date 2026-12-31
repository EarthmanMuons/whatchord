<p align="center">
  <img width="130" src="docs/site/public/images/whatchord_logo.webp" alt="WhatChord logo">
</p>

<h1 align="center">WhatChord</h1>

WhatChord names the chords you play. Connect a MIDI keyboard over Bluetooth or
USB, or tap in the notes by hand. It's free, has no ads, and runs entirely on
your device.

[Try it in your browser](https://whatchord.earthmanmuons.com/try) |
[Website](https://whatchord.earthmanmuons.com) |
[Articles](https://whatchord.earthmanmuons.com/articles/)

<p align="center">
  <img
    src="docs/site/public/images/theme_modes.webp"
    alt="WhatChord identifying a Bm7(b5) chord from the notes B, D, F, and A, shown in its light, dark, and Colorful looks."
    width="640"
  >
</p>

<p align="center">
  <a href="https://apps.apple.com/us/app/whatchord-midi/id6758409779"><img
    src="docs/site/public/images/Download_on_the_App_Store_Badge_US-UK_RGB_blk_092917.svg"
    alt="Download on the App Store"
    width="150"
  ></a>
  &nbsp;
  <a href="https://play.google.com/store/apps/details?id=com.earthmanmuons.whatchord"><img
    src="docs/site/public/images/GetItOnGooglePlay_Badge_Web_color_English.svg"
    alt="Get it on Google Play"
    width="169"
  ></a>
</p>

## Why I made it

I started learning piano as an adult a few years ago. I'm analytical, and I
wanted to understand how music is put together while I was playing it. Most of
the software I found was for desktop computers, and some of it was no longer
maintained. I couldn't find anything open source that could sit on my music
stand. So I wrote my own.

## What it does

Play F A C D, with F in the bass. In F major, WhatChord calls it
[F6](https://whatchord.earthmanmuons.com/try?notes=F+A+C+D&key=F%3Amaj). In C
major, it prefers
[Dm7/F](https://whatchord.earthmanmuons.com/try?notes=F+A+C+D). Both names
describe the same notes, and neither is wrong. The goal is to match what a
musician would expect to see. In the app, tap **Why** to see what tipped the
balance.

WhatChord follows the key as you play and spells the notes to match. If you're
playing with a bassist, Ensemble mode can recognize chords whose roots you've
left out.

You can also build chords and hear them, or explore scales and the chords in
them.

## How it works

The app is built with Flutter. The analysis runs in two pure Dart packages:

- [`whatchord`](packages/whatchord) uses scoring rules to rank the possible
  chord names, based on the notes, bass, voicing, and key. It can explain why
  one name beat another.
- [`whatkey`](packages/whatkey) uses a hidden Markov model to track all 24 major
  and minor keys as you play. When the evidence is ambiguous, it doesn't name a
  key.

I check the results against published chord annotations, recordings of real
performances, and the names other music theory tools give.
[`research`](research) has those experiments, including the ideas that didn't
work. For more background, read
[Why Chord Naming Is Harder Than It Looks](https://whatchord.earthmanmuons.com/articles/why-chord-naming-is-hard.html)
or
[We Can Measure Exactly How Wrong We Are](https://whatchord.earthmanmuons.com/articles/measuring-how-wrong-we-are.html).

## Building

Use the Flutter version listed in [`pubspec.yaml`](pubspec.yaml).

```console
flutter pub get
flutter run
flutter test
```

Run `dart test` inside each package to test the analysis.

You can also name chords from the command line:

```console
$ bin/chord-name F A C D --key=F:maj --textual
F6
$ bin/chord-name F A C D --key=C:maj --textual
Dm7/F
```

## Android APKs

Every [GitHub release](https://github.com/EarthmanMuons/whatchord/releases) has
a signed APK. To get updates without Google Play, add this repository to
[Obtainium](https://obtainium.imranr.dev/) as an app source.

<details>
<summary>Verify the signing certificate</summary>

Builds from Google Play and GitHub are signed with the same key. Check it with
[AppVerifier](https://github.com/soupslurpr/AppVerifier) or Android's own tools,
and don't install a build that doesn't match this SHA-256 fingerprint:

```
com.earthmanmuons.whatchord
E8:21:56:94:BA:A2:E0:A3:48:E6:97:49:3E:8B:A9:92:94:93:5E:46:DD:17:03:2C:3C:67:F3:63:9F:A1:3E:F8
```

</details>

## Wrong chord?

Tap **Why**, then **Analysis details**, then **Copy**.
[Open an issue](https://github.com/EarthmanMuons/whatchord/issues/new?template=incorrect-chord-identification.yml),
paste what you copied, and add the name you expected. You can also
[send an email](SUPPORT.md).

## AI tools

I use Claude Code and OpenAI Codex to write code, tests, and documentation. I
make the design decisions, review the changes, and test the app at my MIDI
keyboard.

## License

WhatChord is released under the [Zero Clause BSD License](LICENSE) (SPDX: 0BSD).

Copyright &copy; 2025&ndash;2026 [Aaron Bull Schaefer][EMAIL] and contributors

[EMAIL]: mailto:aaron@elasticdog.com

Apple, the Apple logo, and App Store are trademarks of Apple Inc., registered in
the U.S. and other countries and regions.

Google Play and the Google Play logo are trademarks of Google LLC.
