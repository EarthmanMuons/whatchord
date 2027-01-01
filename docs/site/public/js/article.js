// Makes the chord names in an article playable. Pressing one brings up a piano
// showing its notes; the piano leaves when that chord scrolls out of view.
(function () {
  "use strict";

  var piano = window.WhatChordPiano;
  var dock = document.querySelector("[data-chord-dock]");
  if (!dock) return;

  var symbolText = dock.querySelector("[data-dock-symbol]");
  var nameText = dock.querySelector("[data-dock-name]");
  var tonesText = dock.querySelector("[data-dock-tones]");
  var pressed = null;
  var engine = null;
  var hiding = null;
  var keys = dock.querySelector("[data-piano]");
  var keyboard = piano.create(keys, play);

  var chords = Array.from(
    document.querySelectorAll(".article-body .chord:not(.not-used)"),
  ).filter(function (chord) {
    return notesOf(chord) && !chord.closest("a, .article-cta");
  });
  if (!chords.length) return;

  var sound = window.WhatChordPianoBar.attachSound(
    dock.querySelector("[data-sound]"),
    keys,
    keyboard,
  );

  chords = chords.map(function (chord) {
    var button = document.createElement("button");
    button.type = "button";
    button.className = chord.className;
    if (chord.dataset.rootless)
      button.dataset.rootless = chord.dataset.rootless;
    button.append.apply(button, chord.childNodes);
    button.setAttribute("aria-pressed", "false");
    button.setAttribute("aria-controls", dock.id);
    chord.replaceWith(button);
    keepWithPunctuation(button);
    button.addEventListener("click", function () {
      if (pressed === button) close();
      else open(button);
    });
    return button;
  });
  // One or two do not need explaining at the top of the page.
  document.querySelector("[data-chord-hint]").hidden = chords.length < 3;

  // Once the chord you pressed has scrolled away, so does the piano.
  var watcher = new IntersectionObserver(function (entries) {
    entries.forEach(function (entry) {
      if (entry.target !== pressed || entry.isIntersecting) return;
      if (!dock.querySelector(":focus-visible")) close();
    });
  });

  // A line can break on either side of a button, which would strand the comma
  // after it or the parenthesis before it.
  function keepWithPunctuation(button) {
    var before = button.previousSibling;
    var after = button.nextSibling;
    var opening =
      before && before.nodeType === 3 && /[(“"]+$/.exec(before.data);
    var closing =
      after && after.nodeType === 3 && /^[).,;:?!”"]+/.exec(after.data);
    if (!opening && !closing) return;
    var group = document.createElement("span");
    group.className = "chord-group";
    button.replaceWith(group);
    if (opening) {
      before.data = before.data.slice(0, opening.index);
      group.append(opening[0]);
    }
    group.append(button);
    if (closing) {
      after.data = after.data.slice(closing[0].length);
      group.append(closing[0]);
    }
  }

  // Rootless chords list the notes that are actually played.
  function notesOf(chord) {
    var rootless = chord.dataset.rootless;
    return rootless
      ? rootless.split(" ").map(Number)
      : piano.voice(chord.textContent);
  }

  function setPressed(button) {
    if (pressed) {
      pressed.setAttribute("aria-pressed", "false");
      watcher.unobserve(pressed);
    }
    pressed = button;
    if (pressed) pressed.setAttribute("aria-pressed", "true");
  }

  function open(button) {
    clearTimeout(hiding);
    setPressed(button);
    dock.hidden = false;
    var symbol = button.textContent.trim().replace(/\s+/g, " ");
    var notes = notesOf(button);
    var label = button.dataset.rootless ? ", without its root" : "";
    show(symbol.replace(" / ", "/"), "", "");
    keyboard.set(notes, dock.classList.contains("is-open"));
    sound.playChord(notes);
    loadEngine().then(function () {
      if (pressed !== button || keyboard.get().join() !== notes.join()) return;
      var found = piano.describe(symbol, notes);
      nameText.textContent = (found ? found.academicName : symbol) + label;
      var spelling = found || piano.identify(notes)[0];
      tonesText.textContent = spelling ? piano.spell(spelling, notes) : "";
    });
    // The next frame has the panel laid out, so it can slide in from below.
    requestAnimationFrame(function () {
      dock.classList.add("is-open");
      var covered =
        button.getBoundingClientRect().bottom +
        24 -
        (window.innerHeight - dock.offsetHeight);
      if (covered > 0) window.scrollBy({ top: covered });
      watcher.observe(button);
    });
  }

  function show(symbol, name, tones) {
    piano.renderSymbol(symbolText, symbol);
    nameText.textContent = name;
    tonesText.textContent = tones;
  }

  function close() {
    var hadFocus = dock.contains(document.activeElement);
    var chord = pressed;
    dock.classList.remove("is-open");
    setPressed(null);
    // Out of the tab order once it has slid away.
    clearTimeout(hiding);
    hiding = setTimeout(function () {
      dock.hidden = true;
    }, 300);
    if (hadFocus && chord) chord.focus();
  }

  var firstButton = dock.querySelector("button");
  dock.querySelector("[data-dock-close]").addEventListener("click", close);

  // The panel sits at the end of the page, so Tab goes into it from the chord
  // that opened it, and out again to whatever follows that chord.
  document.addEventListener("keydown", function (event) {
    if (event.key !== "Tab" || !pressed) return;
    var from = document.activeElement;
    if (from === pressed && !event.shiftKey) {
      event.preventDefault();
      firstButton.focus({ preventScroll: true });
    } else if (from === firstButton && event.shiftKey) {
      event.preventDefault();
      pressed.focus();
    } else if (!event.shiftKey && from.closest("[data-chord-dock] .piano")) {
      // The browser moves on from here.
      pressed.focus();
    }
  });
  document.addEventListener("keydown", function (event) {
    if (event.key === "Escape" && pressed) close();
  });

  // Fetched when the first chord is pressed. Without it, only names are missing.
  function loadEngine() {
    engine =
      engine ||
      new Promise(function (resolve) {
        var script = document.createElement("script");
        script.addEventListener("load", resolve, { once: true });
        script.addEventListener("error", resolve, { once: true });
        script.src = "/js/chord-id.js";
        document.head.append(script);
      });
    return engine;
  }

  function play() {
    loadEngine().then(function () {
      var notes = keyboard.get();
      var best = piano.identify(notes)[0];
      if (best) show(best.symbol, best.academicName, piano.spell(best, notes));
      else show("", "Press some keys", "");
    });
  }
})();
