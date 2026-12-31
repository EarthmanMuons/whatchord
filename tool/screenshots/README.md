# Store and Website Pictures

One command takes every picture for the App Store, Google Play, and the website,
and draws Google Play's feature graphic and the home page's link preview:

```console
mise run screenshots
mise run screenshots iphone
mise run screenshots key whatkey
mise run screenshots ipad key
mise run screenshots explore
mise run screenshots graphic
mise run screenshots --list
```

Name one or more of `iphone`, `ipad`, `android`, and `graphic` to take only
those. Name scenes to take only those pages, on every device that shows them or
on the ones you name. `--list` shows every name. The number is optional, and
`explore` takes every page whose name starts with it. The other pictures stay as
they are, so take everything again when a change shows on every page.

The website's pictures come from `iphone`, and its link preview from `graphic`.
They replace the ones in `docs/site/public/images/`. The store pictures go to
`build/screenshots/`, ready to upload.

It needs Xcode with an iOS simulator runtime, the Android SDK with one emulator,
ImageMagick, and `diagmerge` from toolbox-envy.

## How It Works

- `stage.dart` lists the scenes. Each one starts the real app with a fake MIDI
  piano, plays its notes, and taps its way to the right page. Change what a
  picture shows there.
- `app.dart` runs the app with a small local server that shows one scene at a
  time.
- `capture.mjs` creates temporary simulators, sets the status bar to 9:41 with
  full signal and battery, takes the pictures, and deletes the simulators. It
  runs an existing Android emulator read-only, so nothing done there is saved.
- `graphic_test.dart` draws the feature graphic and link preview with the app's
  own lettering and piano, without a device. Change its words and chords there.

The small images inside the website's articles come from `mise run site:images`
instead.
