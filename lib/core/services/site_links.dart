/// Pages on the WhatChord website that the app links to. Installed versions
/// keep using these addresses, so moving a page needs a redirect.
abstract final class SiteLinks {
  static final articles = Uri.parse(
    'https://whatchord.earthmanmuons.com/articles/',
  );
  static final connectKeyboard = Uri.parse(
    'https://whatchord.earthmanmuons.com/articles/connect-midi-keyboard.html',
  );
}
