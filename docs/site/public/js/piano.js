// The playable piano and the chord helpers shared by every page.
(function () {
  "use strict";

  var LETTERS = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
  var SHARPS = "C C# D D# E F F# G G# A A# B".split(" ");
  var MIN_KEY = 26;
  // The same range as Piano.astro.
  var LOWEST = 36;
  var HIGHEST = 96;
  var DESCRIBE_KEYS = "C F Bb Db Gb G D A E B C#".split(" ");

  function pitchClass(name) {
    var pc = LETTERS[name[0]];
    for (var i = 1; i < name.length; i++) pc += name[i] === "#" ? 1 : -1;
    return (pc + 12) % 12;
  }

  // Lays out note names from the lowest up, each above the one before it.
  function stack(pitchClasses, from) {
    var last = from - 1;
    return pitchClasses.map(function (pc) {
      var note = last + 1;
      while (note % 12 !== pc) note++;
      last = note;
      return note;
    });
  }

  // Places typed note names, lowest first. Lists too tall for the piano gather
  // in the octave above their lowest note.
  function place(pitchClasses) {
    var notes = stack(pitchClasses, 48);
    if (!notes.length || notes[notes.length - 1] <= HIGHEST) return notes;
    return notes.map(function (note) {
      return notes[0] + ((note - notes[0]) % 12);
    });
  }

  // Moves one note by octaves until it is on the piano.
  function reach(note) {
    while (note < LOWEST) note += 12;
    while (note > HIGHEST) note -= 12;
    return note;
  }

  // Moves MIDI notes onto the piano: together by octaves if they fit that way,
  // or else only the ones that are out of reach.
  function fit(midi) {
    var notes = midi.filter(function (note) {
      return Number.isInteger(note) && note >= 0 && note <= 127;
    });
    if (!notes.length) return [];
    var low = Math.min.apply(null, notes);
    var high = Math.max.apply(null, notes);
    var shift = 0;
    while (low + shift < LOWEST) shift += 12;
    while (high + shift > HIGHEST) shift -= 12;
    if (low + shift < LOWEST) shift = 0;
    return notes.map(function (note) {
      return reach(note + shift);
    });
  }

  // Turns a chord symbol into MIDI notes, or null when it isn't one we can
  // play. Checked against the engine by tool/site/check_chord_voicings.mjs.
  function voice(symbol) {
    var text = symbol
      .replace(/\s+/g, "")
      .replaceAll("♯", "#")
      .replaceAll("♭", "b")
      .replaceAll("𝄪", "##")
      .replaceAll("𝄫", "bb")
      .replaceAll("−", "m")
      .replaceAll("°", "dim")
      .replaceAll("Δ", "maj");
    var parts = /^([A-G](?:##?|bb?)?)(.*?)(?:\/([A-G](?:##?|bb?)?))?$/.exec(
      text,
    );
    if (!parts) return null;

    var tones = { 1: 0, 3: 4, 5: 7 };
    var rest = parts[2];
    var major7 = false;
    function eat(pattern) {
      var match = pattern.exec(rest);
      if (match) rest = rest.slice(match[0].length);
      return match;
    }

    var diminished = false;
    if (eat(/^dim/)) {
      diminished = true;
      tones[3] = 3;
      tones[5] = 6;
    } else if (eat(/^ø/)) {
      tones[3] = 3;
      tones[5] = 6;
    } else if (eat(/^(aug|\+)/)) {
      tones[5] = 8;
    } else if (eat(/^m(?!aj)/)) {
      tones[3] = 3;
    }
    if (eat(/^\(?maj(?=\d)/)) major7 = true;

    // A plain extension in parentheses, as in F♯(13,♯11), is still a stack.
    var size = eat(/^\(?(6\/9|13|11|9|7|6)/);
    if (size) {
      size = size.slice(1);
      if (size[0][0] === "6") tones[6] = 9;
      else tones[7] = major7 ? 11 : diminished ? 9 : 10;
      if (size[0] !== "6" && size[0] !== "7") tones[9] = 14;
      if (size[0] === "11") tones[11] = 17;
      if (size[0] === "13") tones[13] = 21;
    } else if (major7) {
      return null;
    }

    while (rest) {
      var match;
      if (eat(/^[(),]/)) continue;
      if ((match = eat(/^sus([24]?)/))) {
        tones[3] = match[1] === "2" ? 2 : 5;
      } else if (eat(/^omit3/)) {
        delete tones[3];
      } else if ((match = eat(/^(?:add)?([#b]?)(13|11|9|5)/))) {
        var degree = Number(match[2]);
        var shift = match[1] === "#" ? 1 : match[1] === "b" ? -1 : 0;
        if (degree === 5 && !shift) return null;
        tones[degree] = { 5: 7, 9: 14, 11: 17, 13: 21 }[degree] + shift;
      } else {
        return null;
      }
    }

    var root = pitchClass(parts[1]);
    var intervals = Object.values(tones).sort(function (a, b) {
      return a - b;
    });
    if (!parts[3]) {
      return intervals.map(function (interval) {
        return 48 + root + interval;
      });
    }

    var bass = pitchClass(parts[3]);
    var above = intervals
      .map(function (interval) {
        return (root + interval - bass + 24) % 12;
      })
      .filter(function (interval) {
        return interval > 0;
      })
      .sort(function (a, b) {
        return a - b;
      });
    return [0].concat(above).map(function (interval) {
      return 48 + bass + interval;
    });
  }

  // A chord takes three notes, as in the app. Octaves count, but one note in
  // several octaves is still that note.
  function isChord(notes) {
    var pitchClasses = notes.map(function (note) {
      return note % 12;
    });
    return new Set(notes).size > 2 && new Set(pitchClasses).size > 1;
  }

  // Names MIDI notes with the app's engine, best name first. Fewer notes than a
  // chord get one name, for the note or the interval.
  function identify(notes, key, mode) {
    var sorted = Array.from(new Set(notes)).sort(function (a, b) {
      return a - b;
    });
    if (!sorted.length || !window.whatchordIdentify) return [];
    var result = JSON.parse(
      window.whatchordIdentify(
        sorted
          .map(function (note) {
            return isChord(sorted) ? SHARPS[note % 12] : note;
          })
          .join(" "),
        key || "C:maj",
        "textual",
        mode || "solo",
      ),
    );
    return result.reading ? [result.reading] : result.candidates;
  }

  // Finds what the engine says about a written chord: its spoken name and its
  // notes, spelled the way the symbol spells them. Tries other keys because the
  // key decides between names like D♯ and E♭.
  function describe(symbol, notes) {
    var target = plain(symbol);
    for (var i = 0; i < DESCRIBE_KEYS.length * 2; i++) {
      var found = identify(
        notes,
        DESCRIBE_KEYS[i >> 1] + ":maj",
        i % 2 ? "ensemble" : "solo",
      ).find(function (candidate) {
        return plain(candidate.symbol) === target;
      });
      if (found) return found;
    }
    return null;
  }

  // Lists the notes on the piano, lowest first, the way the chord spells them.
  // A note or an interval already says which notes it has.
  function spell(candidate, notes) {
    if (!candidate.chordTones) return "";
    var names = {};
    (candidate.chordTones + " " + candidate.alsoPlayedNotes)
      .trim()
      .split(/\s+/)
      .forEach(function (name) {
        names[pitchClass(toAscii(name))] = name;
      });
    var pitchClasses = notes
      .slice()
      .sort(function (a, b) {
        return a - b;
      })
      .map(function (note) {
        return note % 12;
      });
    return Array.from(new Set(pitchClasses))
      .map(function (pc) {
        return names[pc];
      })
      .join("-");
  }

  function toAscii(name) {
    return name
      .replaceAll("𝄪", "##")
      .replaceAll("𝄫", "bb")
      .replaceAll("♯", "#")
      .replaceAll("♭", "b");
  }

  // Different ways to write one chord compare equal.
  function plain(symbol) {
    return symbol
      .replace(/[\s(),]|add/g, "")
      .replace("−", "m")
      .replace("°", "dim")
      .replace("Δ", "maj")
      .replace("+", "aug")
      .replace("ø7", "m7♭5")
      .replace(/sus(?![24])/, "sus4");
  }

  // Matches the app's symbol: heavy root, lighter quality, quiet bass. The text
  // content stays the plain symbol so it copies correctly. A long one shrinks by
  // its length, and can only break between its parts. An interval is two notes
  // with an arrow between them, which takes up the width of two letters.
  function renderSymbol(element, symbol) {
    var parts = /^([A-G][♯♭𝄪𝄫]*)(.*?)(\/[A-G][♯♭𝄪𝄫]*)?$/u.exec(symbol || "");
    var length = Array.from((symbol || "").replace("→", "→ ")).length;
    element.style.setProperty("--length", length || 1);
    element.textContent = parts ? "" : symbol || "";
    if (!parts) return;
    if (parts[2][0] === "→") {
      var arrow = document.createElement("span");
      arrow.className = "sym-arrow";
      arrow.textContent = "→";
      element.append(arrow, parts[2].slice(1));
    } else {
      (parts[2].match(/\(?[^,(]+,?/g) || []).forEach(function (part, i) {
        if (i || part[0] === "(") element.append(document.createElement("wbr"));
        element.append(part);
      });
    }
    var root = document.createElement("b");
    root.textContent = parts[1];
    element.prepend(root);
    if (parts[3]) {
      var bass = document.createElement("span");
      bass.className = "sym-bass";
      bass.textContent = parts[3];
      element.append(document.createElement("wbr"), bass);
    }
  }

  function create(element, onPlay) {
    var keys = Array.from(element.querySelectorAll("button"));
    var lit = new Set();
    // The notes to name. They stay after a MIDI keyboard's keys go up.
    var named = [];
    // Whether they came from a MIDI keyboard.
    var live = false;

    var stop = element.querySelector('button[tabindex="0"]');

    // The piano is one tab stop, wherever you last were or the chord begins.
    function setStop(key) {
      stop.tabIndex = -1;
      stop = key;
      stop.tabIndex = 0;
    }

    function paint() {
      keys.forEach(function (key) {
        key.setAttribute("aria-pressed", String(lit.has(+key.dataset.note)));
      });
    }

    function litKeys() {
      return keys.filter(function (key) {
        return lit.has(+key.dataset.note);
      });
    }

    // Narrows the keys only as far as a wide chord needs, then centers it.
    function reveal(smooth) {
      element.style.removeProperty("--key");
      var shown = litKeys();
      if (!shown.length || !element.clientWidth) return;
      var bounds = function () {
        var boxes = shown.map(function (key) {
          return key.getBoundingClientRect();
        });
        return {
          left: Math.min.apply(
            null,
            boxes.map(function (box) {
              return box.left;
            }),
          ),
          right: Math.max.apply(
            null,
            boxes.map(function (box) {
              return box.right;
            }),
          ),
        };
      };
      var span = bounds();
      var keyWidth = keys[0].getBoundingClientRect().width;
      var needed = (span.right - span.left) / keyWidth + 0.5;
      if (needed * keyWidth > element.clientWidth) {
        element.style.setProperty(
          "--key",
          Math.max(MIN_KEY, element.clientWidth / needed) + "px",
        );
        span = bounds();
      }
      var center = (span.left + span.right) / 2;
      var box = element.getBoundingClientRect();
      element.scrollTo({
        left: element.scrollLeft + center - (box.left + box.width / 2),
        behavior: smooth ? "smooth" : "instant",
      });
    }

    function setNamed(notes) {
      named = notes;
      element.dispatchEvent(new Event("noteschange"));
    }

    function name(notes) {
      setNamed(notes);
      if (onPlay) onPlay(notes.slice());
    }

    function smoothly() {
      return !matchMedia("(prefers-reduced-motion: reduce)").matches;
    }

    function outOfSight(key) {
      var box = element.getBoundingClientRect();
      var drawn = key.getBoundingClientRect();
      return drawn.left < box.left - 1 || drawn.right > box.right + 1;
    }

    element.addEventListener("click", function (event) {
      var key = event.target.closest("button");
      if (!key) return;
      var note = +key.dataset.note;
      live = false;
      if (!lit.delete(note)) lit.add(note);
      setStop(key);
      paint();
      name(Array.from(lit));
    });

    element.addEventListener("focusin", function (event) {
      var key = event.target.closest("button");
      if (key) setStop(key);
    });

    // Arrow keys move between notes.
    element.addEventListener("keydown", function (event) {
      var step = { ArrowLeft: -1, ArrowRight: 1 }[event.key];
      var from = event.target.closest("button");
      if (!step || !from) return;
      var next = element.querySelector(
        '[data-note="' + (+from.dataset.note + step) + '"]',
      );
      if (!next) return;
      event.preventDefault();
      next.focus();
    });

    var width = element.clientWidth;
    new ResizeObserver(function () {
      if (element.clientWidth === width) return;
      width = element.clientWidth;
      reveal(false);
    }).observe(element);

    return {
      focus: function () {
        stop.focus({ preventScroll: true });
      },
      get: function () {
        return named.slice();
      },
      // Lights the keys held down on a MIDI keyboard, without naming them.
      hold: function (notes) {
        live = true;
        lit = new Set(notes.map(reach));
        paint();
        if (litKeys().some(outOfSight)) reveal(smoothly());
        if (!lit.size) element.dispatchEvent(new Event("letgo"));
      },
      isLive: function () {
        return live;
      },
      lit: function () {
        return Array.from(lit);
      },
      name: name,
      // Notes beyond the piano light up where they fit on it, but keep their own
      // octaves for naming and playing.
      set: function (notes, smooth) {
        live = false;
        lit = new Set(fit(notes));
        setNamed(notes.slice());
        paint();
        if (lit.size && !element.contains(document.activeElement)) {
          setStop(litKeys()[0] || stop);
        }
        reveal(smooth && smoothly());
      },
      strike: function () {
        litKeys().forEach(function (key) {
          key.animate(
            [{ filter: "brightness(0.72)" }, { filter: "brightness(1)" }],
            { duration: 350, easing: "ease-out" },
          );
        });
      },
    };
  }

  window.WhatChordPiano = {
    create: create,
    describe: describe,
    identify: identify,
    isChord: isChord,
    pitchClass: pitchClass,
    place: place,
    renderSymbol: renderSymbol,
    spell: spell,
    voice: voice,
  };
})();
