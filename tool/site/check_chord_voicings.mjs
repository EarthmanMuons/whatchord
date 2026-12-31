// Checks that every chord symbol an article makes playable lights up notes the
// engine gives that same name.
import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import { runInThisContext } from "node:vm";

const site = new URL("../../docs/site/", import.meta.url).pathname;
const articles = join(site, "src/content/articles");

globalThis.window = globalThis;
for (const script of ["chord-id.js", "piano.js"]) {
  runInThisContext(await readFile(join(site, "public/js", script), "utf8"));
}

// Different ways to write one chord compare equal, as do C♯ and D♭.
const simplify = (symbol) =>
  symbol
    .replace(/[\s(),]|add/g, "")
    .replace("−", "m")
    .replace("°", "dim")
    .replace("Δ", "maj")
    .replace("+", "aug")
    .replace("ø7", "m7♭5")
    .replace(/sus(?![24])/, "sus4")
    .replace(
      /(^|\/)([A-G])([♯♭]?)/g,
      (_, start, letter, accidental) =>
        start +
        window.WhatChordPiano.pitchClass(
          letter + accidental.replace("♯", "#").replace("♭", "b"),
        ),
    );

// Names that the engine writes another way, checked by hand.
const reviewed = new Set(["D9sus4(♭13) / C"]);
// C7alt stands for several chords, so there is no single one to play.
const unplayable = new Set(["C7alt"]);
const skipped = new Set();
const wrong = [];
let playable = 0;

for (const file of await readdir(articles)) {
  const source = await readFile(join(articles, file), "utf8");
  const symbols = source.matchAll(
    /<span\s+class="chord"(?:\s+data-rootless="([\d ]+)")?\s*>([^<]+)<\/span\s*>/g,
  );
  for (const [, rootless, raw] of symbols) {
    const symbol = raw.replace(/\s+/g, " ").trim();
    const notes = rootless
      ? rootless.split(" ").map(Number)
      : window.WhatChordPiano.voice(symbol);
    if (!notes) {
      skipped.add(symbol);
      if (!unplayable.has(symbol)) wrong.push(`${file}: can't play ${symbol}`);
      continue;
    }
    playable++;
    const names = ["solo", "ensemble"].flatMap((mode) =>
      window.WhatChordPiano.identify(notes, "C:maj", mode).map((c) => c.symbol),
    );
    if (reviewed.has(symbol)) continue;
    if (!names.some((name) => simplify(name) === simplify(symbol))) {
      wrong.push(`${file}: ${symbol} plays ${notes} (${names.join(", ")})`);
    }
  }
}

console.log(`${playable} playable, not playable: ${[...skipped].join(", ")}`);
if (wrong.length) {
  console.error(wrong.join("\n"));
  process.exitCode = 1;
}
