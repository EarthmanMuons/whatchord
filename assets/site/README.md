# Website Pictures

Every picture and video on the website comes from the app itself:

- `mise run screenshots` takes the homepage pictures and films its two videos.
  See [Store and Website Pictures](../../tool/screenshots/README.md).
- `mise run site:images` renders the small images inside the articles. See
  [App Images](../../docs/site/README.md#app-images).
- `mise run site:social` draws the homepage's social preview from the newest
  homepage picture. Run it after `mise run screenshots`.
