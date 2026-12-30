# Store and Website Pictures

One command takes every picture for the App Store, Google Play, and the website,
draws Google Play's feature graphic, and films the website's videos:

```console
mise run screenshots
mise run screenshots iphone
mise run screenshots key whatkey
mise run screenshots ipad key
mise run screenshots explore videos
mise run screenshots graphic
mise run screenshots --list
```

Name one or more of `iphone`, `ipad`, `android`, `videos`, and `graphic` to take
only those. Name scenes to take only those pages, on every device that shows
them or on the ones you name. `--list` shows every name. The number is optional,
and `explore` takes every page whose name starts with it. Add `videos` to film
those too. The other pictures stay as they are, so take everything again when a
change shows on every page.

The videos use the status bar from the last `iphone` run. The website's pictures
and videos come from `iphone` and replace the ones in
`docs/site/public/images/`. The store pictures go to `build/screenshots/`, ready
to upload.

It needs Xcode with an iOS simulator runtime, the Android SDK with one emulator,
ImageMagick, FFmpeg, and `diagmerge` from toolbox-envy.

## How It Works

- `stage.dart` lists the scenes. Each one starts the real app with a fake MIDI
  piano, plays its notes, and taps its way to the right page. Change what a
  picture shows there.
- `app.dart` runs the app with a small local server that shows one scene at a
  time.
- `capture.mjs` creates temporary simulators, sets the status bar to 9:41 with
  full signal and battery, takes the pictures, and deletes the simulators. It
  runs an existing Android emulator read-only, so nothing done there is saved.
- `videos_test.dart` films the videos by stepping the app one frame at a time
  without a device.
- `graphic_test.dart` draws the feature graphic with the app's own lettering,
  also without a device. Change its words and chords there.

The small images inside the website's articles come from `mise run site:images`
instead.
