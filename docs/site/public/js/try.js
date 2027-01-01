// Drives the browser chord-identification demo (try.html). Reads typed notes or the piano, calls
// the compiled Dart engine (window.whatchordIdentify), and renders results.
// Seeds musical state from and writes it to the URL query string so links are
// shareable. Presentation preferences remain local to the viewer.
(function () {
  "use strict";

  // All 15 conventional key signatures per mode, chromatic ascending with
  // enharmonic spellings listed together (e.g. C# and Db major, D# and Eb
  // minor).
  var ROOTS = {
    maj: [
      "C",
      "C#",
      "Db",
      "D",
      "Eb",
      "E",
      "F",
      "F#",
      "Gb",
      "G",
      "Ab",
      "A",
      "Bb",
      "B",
      "Cb",
    ],
    min: [
      "C",
      "C#",
      "D",
      "D#",
      "Eb",
      "E",
      "F",
      "F#",
      "G",
      "G#",
      "Ab",
      "A",
      "A#",
      "Bb",
      "B",
    ],
  };
  var PC = {
    C: 0,
    "C#": 1,
    Db: 1,
    D: 2,
    "D#": 3,
    Eb: 3,
    E: 4,
    F: 5,
    "F#": 6,
    Gb: 6,
    G: 7,
    "G#": 8,
    Ab: 8,
    A: 9,
    "A#": 10,
    Bb: 10,
    B: 11,
    Cb: 11,
  };
  var DEFAULT_MODE = "maj";
  var DEFAULT_NOTATION = "textual";
  var NOTATION_STORAGE_KEY = "whatchord.notation";
  var MAX_NOTES_CHARACTERS = 512;
  var SITE_HOST = "whatchord.earthmanmuons.com";
  var ANDROID_PACKAGE = "com.earthmanmuons.whatchord";
  var IS_ANDROID = /android/i.test(navigator.userAgent);
  // iPadOS reports as "MacIntel"; the touch-point check catches iPad Safari.
  var IS_IOS =
    /iphone|ipad|ipod/i.test(navigator.userAgent) ||
    (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
  // On iOS the native Smart App Banner already offers the app, so hide the
  // "Get the app" button (see try.css) to avoid a clashing second prompt.
  if (IS_IOS) document.documentElement.classList.add("is-ios");
  // Matches the static <title> in try.html; restored when there is no result
  // to show. The Worker overrides the served title for seeded links, so we
  // cannot read this back from document.title at boot.
  var DEFAULT_TITLE =
    "Piano Chord Identifier: Name a Chord From Its Notes | WhatChord";

  var els = {
    notes: document.getElementById("notes-input"),
    clear: document.getElementById("clear-notes"),
    keyRoot: document.getElementById("key-root"),
    keyMode: document.getElementById("key-mode"),
    notation: document.getElementById("notation"),
    playing: document.getElementById("playing-mode"),
    status: document.getElementById("status"),
    resultsHead: document.getElementById("results-head"),
    chosen: document.getElementById("chosen"),
    others: document.getElementById("others"),
    candidates: document.getElementById("candidates"),
    copyLink: document.getElementById("copy-link"),
    copyStatus: document.getElementById("copy-status"),
    copyLabel: document.querySelector("#copy-link .copy-label"),
    openApp: document.getElementById("open-app"),
  };

  var piano = window.WhatChordPiano;
  // Flat keys write the notes you press with flats.
  var FLAT_KEYS = /^([A-G]b|F):maj$|^([A-G]b|[CDFG]):min$/;
  var FLATS = "C Db D Eb E F Gb G Ab A Bb B".split(" ");
  var SHARPS = "C C# D D# E F F# G G# A A# B".split(" ");
  var keys = document.querySelector(".try-dock [data-piano]");
  var keyboard = piano.create(keys, function (played) {
    var names = FLAT_KEYS.test(currentKey()) ? FLATS : SHARPS;
    els.notes.value = played
      .sort(function (a, b) {
        return a - b;
      })
      .map(function (note) {
        return names[note % 12];
      })
      .join(" ");
    state.canonicalNotes = null;
    state.fromPiano = true;
    syncClear();
    run();
  });

  var bar = window.WhatChordPianoBar.attach(
    document.querySelector("[data-piano-bar]"),
    keys,
    keyboard,
  );

  var state = {
    fromPiano: false,
    mode: DEFAULT_MODE,
    notation: loadNotation(),
    // Playing context; deliberately not persisted so a fresh visit is solo.
    ensemble: false,
    canonicalNotes: null,
  };

  function loadNotation() {
    try {
      var notation = localStorage.getItem(NOTATION_STORAGE_KEY);
      return notation === "symbolic" || notation === "textual"
        ? notation
        : DEFAULT_NOTATION;
    } catch {
      return DEFAULT_NOTATION;
    }
  }

  function saveNotation(notation) {
    try {
      localStorage.setItem(NOTATION_STORAGE_KEY, notation);
    } catch {
      // Storage can be unavailable in private browsing or restricted contexts.
    }
  }

  // ─── Key dropdown (mode-aware) ─────────────────────────────────

  function glyph(label) {
    return label.replace("#", "♯").replace("b", "♭");
  }

  // Rebuilds the root options for the current mode, keeping the same pitch
  // class selected (so switching major<->minor respells, e.g. Db <-> C#).
  function rebuildKeyRoot(pc) {
    var list = ROOTS[state.mode];
    var selected = list[0];
    els.keyRoot.innerHTML = "";
    list.forEach(function (label) {
      var opt = document.createElement("option");
      opt.value = label;
      opt.textContent = glyph(label);
      els.keyRoot.appendChild(opt);
      if (PC[label] === pc) selected = label;
    });
    els.keyRoot.value = selected;
  }

  // ─── Controls ──────────────────────────────────────────────────

  function setSegmented(group, attr, value) {
    Array.prototype.forEach.call(
      group.querySelectorAll("button"),
      function (b) {
        b.setAttribute("aria-pressed", String(b.getAttribute(attr) === value));
      },
    );
  }

  els.keyMode.addEventListener("click", function (e) {
    var btn = e.target.closest("button");
    if (!btn) return;
    state.mode = btn.getAttribute("data-mode");
    setSegmented(els.keyMode, "data-mode", state.mode);
    rebuildKeyRoot(PC[els.keyRoot.value]);
    scheduleRun();
  });

  els.notation.addEventListener("click", function (e) {
    var btn = e.target.closest("button");
    if (!btn) return;
    state.notation = btn.getAttribute("data-notation");
    saveNotation(state.notation);
    setSegmented(els.notation, "data-notation", state.notation);
    scheduleRun();
  });

  els.playing.addEventListener("click", function (e) {
    var btn = e.target.closest("button");
    if (!btn) return;
    state.ensemble = btn.getAttribute("data-playing") === "ensemble";
    setSegmented(
      els.playing,
      "data-playing",
      state.ensemble ? "ensemble" : "solo",
    );
    scheduleRun();
  });

  els.keyRoot.addEventListener("change", scheduleRun);
  els.notes.addEventListener("input", function () {
    state.canonicalNotes = null;
    state.fromPiano = false;
    syncClear();
    scheduleRun();
  });
  // Plays the typed notes, and uncovers the piano if a touch keyboard is up.
  els.notes.addEventListener("keydown", function (e) {
    if (e.key !== "Enter") return;
    e.preventDefault();
    if (!hasFinePointer()) els.notes.blur();
    clearTimeout(timer);
    run();
    if (state.canonicalNotes) bar.play();
  });

  els.clear.addEventListener("click", function () {
    els.notes.value = "";
    state.fromPiano = false;
    syncClear();
    els.notes.focus();
    scheduleRun();
  });

  function hasFinePointer() {
    return window.matchMedia("(pointer: fine)").matches;
  }

  // Shows the clear button only when the input has text.
  function syncClear() {
    els.clear.hidden = els.notes.value.length === 0;
  }

  els.copyLink.addEventListener("click", function () {
    var url = location.origin + "/try" + buildQuery();
    var report = function (text) {
      els.copyLabel.textContent = text;
      els.copyStatus.textContent = text;
      setTimeout(function () {
        els.copyLabel.textContent = "Copy link";
        els.copyStatus.textContent = "";
      }, 1500);
    };
    var done = report.bind(null, "Link copied");
    var failed = report.bind(null, "Couldn’t copy");
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(url).then(done, failed);
    } else {
      failed();
    }
  });

  // ─── State <-> URL ─────────────────────────────────────────────

  function currentKey() {
    return els.keyRoot.value + ":" + state.mode;
  }

  function buildQuery() {
    var params = new URLSearchParams();
    if (state.canonicalNotes) params.set("notes", state.canonicalNotes);
    if (currentKey() !== "C:" + DEFAULT_MODE) params.set("key", currentKey());
    if (state.ensemble) params.set("mode", "ensemble");
    var q = params.toString();
    return q ? "?" + q : "";
  }

  function syncUrl() {
    var path = location.protocol === "file:" ? location.pathname : "/try";
    history.replaceState(null, "", path + buildQuery());
  }

  // Android has no native smart banner, so offer an explicit deep link. The
  // intent URL opens the app when installed and falls back to this page when
  // not. Shown only on Android, and only when there is a chord to open.
  function updateOpenAppLink() {
    if (!IS_ANDROID || !state.canonicalNotes) {
      els.openApp.hidden = true;
      return;
    }
    var query = buildQuery();
    var httpsUrl = "https://" + SITE_HOST + "/try" + query;
    els.openApp.href =
      "intent://" +
      SITE_HOST +
      "/try" +
      query +
      "#Intent;scheme=https;package=" +
      ANDROID_PACKAGE +
      ";S.browser_fallback_url=" +
      encodeURIComponent(httpsUrl) +
      ";end";
    els.openApp.hidden = false;
  }

  // Keeps the tab title in step with the current result, same format the
  // Worker uses for shared links, so it no longer reflects a stale seeded
  // chord once the user starts typing their own notes.
  function syncTitle(result) {
    if (result && result.ok && result.candidates.length) {
      document.title =
        result.input.notes.join(" ") +
        " → " +
        result.candidates[0].symbol +
        " | WhatChord";
    } else {
      document.title = DEFAULT_TITLE;
    }
  }

  // Applies URL params and returns the pitch class to preselect in the key
  // dropdown (defaults to C).
  function seedFromUrl() {
    var params = new URLSearchParams(location.search);
    var rootPc = 0;

    var key = params.get("key");
    if (key) {
      var parts = key.split(":");
      var mode = (parts[1] || "").toLowerCase().slice(0, 3);
      if (mode === "min" || mode === "maj") state.mode = mode;
      if (parts[0] in PC) rootPc = PC[parts[0]];
    }
    setSegmented(els.keyMode, "data-mode", state.mode);

    setSegmented(els.notation, "data-notation", state.notation);

    state.ensemble = params.get("mode") === "ensemble";
    setSegmented(
      els.playing,
      "data-playing",
      state.ensemble ? "ensemble" : "solo",
    );

    var notes = params.get("notes");
    if (notes !== null) {
      els.notes.value =
        notes.length <= MAX_NOTES_CHARACTERS
          ? notes
          : notes.slice(0, MAX_NOTES_CHARACTERS + 1);
    }

    return rootPc;
  }

  // ─── Rendering ─────────────────────────────────────────────────

  function setStatus(text, kind) {
    els.status.textContent = text || "";
    els.status.className = "try-status" + (kind ? " is-" + kind : "");
  }

  function render(result) {
    els.candidates.textContent = "";
    els.others.hidden = true;
    els.resultsHead.hidden = !result.ok;

    if (!result.ok) {
      renderChosen(null, "I can’t read those notes");
      setStatus(result.errors.join(" "), "error");
      return;
    }
    setStatus((result.warnings || []).join(" "), "warning");

    renderChosen(
      result.reading || result.candidates[0],
      "No name for these notes",
    );
    result.candidates.slice(1).forEach(function (candidate) {
      els.candidates.appendChild(renderOther(candidate));
    });
    els.others.hidden = result.candidates.length < 2;
  }

  function line(className, text) {
    var element = document.createElement("p");
    element.className = className;
    element.textContent = text;
    return element;
  }

  function symbolLine(symbol) {
    var element = line("sym", "");
    piano.renderSymbol(element, symbol);
    return element;
  }

  function renderChosen(candidate, fallback) {
    els.chosen.textContent = "";
    if (!candidate) {
      els.chosen.append(line("try-empty", fallback));
      return;
    }
    els.chosen.append(
      symbolLine(candidate.symbol),
      line("try-name", candidate.academicName),
    );
    if (candidate.chordTones) els.chosen.append(tonesLine(candidate));
  }

  function renderOther(candidate) {
    var row = document.createElement("li");
    row.className = "is-" + candidate.class;
    var likelihood = document.createElement("span");
    likelihood.className = "tier tier-" + candidate.class;
    likelihood.textContent =
      candidate.class === "possible" ? "Possible" : "Unlikely";
    row.append(
      symbolLine(candidate.symbol),
      likelihood,
      line("try-name", candidate.academicName),
      tonesLine(candidate),
    );
    return row;
  }

  function tonesLine(candidate) {
    var element = line("try-tones", "");
    element.append(noteList(candidate.chordTones));
    if (candidate.alsoPlayedNotes) {
      element.append(", also playing ", noteList(candidate.alsoPlayedNotes));
    }
    return element;
  }

  function noteList(value) {
    var element = document.createElement("span");
    element.className = "notes";
    element.textContent = value.trim().split(/\s+/).join("-");
    return element;
  }

  // Shows typed notes on the piano. Notes played there stay where they are.
  function showOnPiano(input) {
    if (state.fromPiano) return;
    var pitchClasses = input.notes.map(function (name) {
      return piano.pitchClass(toAsciiNote(name).replace("x", "##"));
    });
    keyboard.set(
      input.midi.length ? input.midi : piano.place(pitchClasses),
      true,
    );
  }

  // ─── Run loop ──────────────────────────────────────────────────

  var timer = null;
  function scheduleRun() {
    clearTimeout(timer);
    timer = setTimeout(run, 120);
  }

  function run() {
    var notes = els.notes.value;
    if (!notes.trim()) {
      state.canonicalNotes = null;
      syncUrl();
      syncTitle(null);
      els.candidates.textContent = "";
      els.others.hidden = true;
      els.resultsHead.hidden = true;
      renderChosen(null, "Press some keys, or type a few notes");
      showOnPiano({ notes: [], midi: [] });
      updateOpenAppLink();
      setStatus("");
      return;
    }
    var json = window.whatchordIdentify(
      notes,
      currentKey(),
      state.notation,
      state.ensemble ? "ensemble" : "solo",
    );
    var result = JSON.parse(json);
    state.canonicalNotes = result.ok ? linkNotes(result.input) : null;
    // The note names leave out the octaves, which the piano knows. A link needs
    // them too when the interval is wider than its note names say.
    if (result.reading && state.fromPiano && keyboard.get().length === 2) {
      var played = keyboard.get().sort(function (a, b) {
        return a - b;
      });
      var reading = piano.identify(played, currentKey())[0];
      if (reading.academicName !== result.reading.academicName) {
        state.canonicalNotes = played.join(" ");
      }
      result.reading = reading;
    }
    syncUrl();
    syncTitle(result);
    render(result);
    showOnPiano(result.ok ? result.input : { notes: [], midi: [] });
    updateOpenAppLink();
  }

  // MIDI numbers stay numbers in a link, because names would lose the octaves.
  function linkNotes(input) {
    return (input.midi.length ? input.midi : input.notes.map(toAsciiNote)).join(
      " ",
    );
  }

  function toAsciiNote(note) {
    return note
      .replaceAll("𝄪", "x")
      .replaceAll("𝄫", "bb")
      .replaceAll("♯", "#")
      .replaceAll("♭", "b");
  }

  // ─── Boot ──────────────────────────────────────────────────────

  function start() {
    var rootPc = seedFromUrl();
    rebuildKeyRoot(rootPc);
    syncClear();
    run();
    // A touch keyboard would cover the piano.
    if (hasFinePointer()) els.notes.focus();
  }

  if (window.whatchordReady) {
    start();
  } else {
    window.addEventListener("whatchord-ready", start, { once: true });
  }
})();
