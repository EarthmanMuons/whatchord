// The home page plays its own examples: each section lights its chord on the
// piano as you reach it, and the piano names whatever you press.
(function () {
  "use strict";

  var piano = window.WhatChordPiano;
  var dock = document.querySelector("[data-home-dock]");
  var dockSymbol = dock.querySelector("[data-dock-symbol]");
  var stage = document.querySelector(".stage");
  var keyPanel = document.querySelector(".key-panel");
  var sections = Array.from(document.querySelectorAll(".home > section"));
  var spoken = document.querySelector("[data-spoken]");
  var current = null;
  // Set once you play something, so scrolling does not take it away.
  var yours = false;
  // Long enough to change chords on a MIDI keyboard without the example
  // flashing up in between.
  var LET_GO_MS = 1500;
  var lettingGo = null;

  var keys = dock.querySelector("[data-piano]");
  var keyboard = piano.create(keys, play);
  var bar = window.WhatChordPianoBar.attach(
    dock.querySelector("[data-piano-bar]"),
    keys,
    keyboard,
  );

  function notesOf(section) {
    return section.dataset.notes.split(" ").map(Number);
  }

  function isExample(notes, section) {
    if (!section.dataset.notes) return false;
    var example = notesOf(section);
    return (
      notes.length === example.length &&
      example.every(function (note) {
        return notes.includes(note);
      })
    );
  }

  // The notes of the chord named at the top of the page.
  var staged = notesOf(stage);

  function nameStage(notes) {
    staged = notes;
    var names = piano.identify(notes);
    var best = names[0];
    var other = names[1] && names[1].class === "possible" ? names[1] : null;
    piano.renderSymbol(
      stage.querySelector("[data-stage-symbol]"),
      best ? best.symbol : "",
    );
    stage.querySelector("[data-stage-name]").textContent = best
      ? best.academicName
      : !notes.length
        ? "Press some keys"
        : !window.whatchordReady
          ? "Loading chord names…"
          : "No name for these notes";
    var otherLine = stage.querySelector("[data-stage-other]");
    otherLine.textContent = other ? "or " : "";
    if (other) {
      var symbol = document.createElement("span");
      symbol.className = "sym";
      piano.renderSymbol(symbol, other.symbol);
      otherLine.append(symbol);
    }
  }

  // Someone is playing: name it at the top of the page, or in the tab above the
  // piano once the top has scrolled away.
  function play(notes) {
    yours = notes.length > 0 && !isExample(notes, current);
    if (current === stage) {
      // Announce names from the first key press on, not while scrolling.
      stage.querySelector("[data-stage]").setAttribute("aria-live", "polite");
      nameStage(notes);
      return;
    }
    nameTab();
  }

  function nameTab() {
    var best = piano.identify(keyboard.get(), current.dataset.key)[0];
    piano.renderSymbol(dockSymbol, best ? best.symbol : "");
    dock.classList.toggle("is-played", yours);
  }

  function showExample(section) {
    yours = false;
    enter(section);
  }

  // For clicks only. An example that lights up by itself stays silent.
  function playExample(section) {
    showExample(section);
    bar.play();
  }

  keys.addEventListener("noteschange", function () {
    dock.classList.toggle("is-live", keyboard.isLive());
  });

  function hasLetGo() {
    return keyboard.isLive() && !keyboard.lit().length && !lettingGo;
  }

  // Brings the example back after you let go of a MIDI keyboard. At the top of
  // the page, a chord's name stays up to be read until you scroll away.
  keys.addEventListener("letgo", function () {
    clearTimeout(lettingGo);
    lettingGo = setTimeout(function () {
      lettingGo = null;
      var readable = current === stage && piano.isChord(staged);
      if (hasLetGo() && !readable) showExample(current);
    }, LET_GO_MS);
  });

  function enter(section) {
    if (hasLetGo()) yours = false;
    current = section;
    dock.classList.toggle("is-low", section !== stage);
    var away = !section.dataset.notes;
    dock.classList.toggle("is-away", away);
    if (away) return;
    if (yours && !isExample(keyboard.get(), section)) {
      if (section === stage) nameStage(keyboard.get());
      else nameTab();
      return;
    }
    yours = false;
    dock.classList.remove("is-played");
    keyboard.set(notesOf(section), true);
    if (section === stage && window.whatchordReady) {
      stage.querySelector("[data-stage]").removeAttribute("aria-live");
      nameStage(notesOf(section));
    }
  }

  function follow() {
    // Keep the piano still for someone using it from the keyboard.
    if (dock.querySelector(":focus-visible")) return;
    var line = window.innerHeight * 0.45;
    var reached = sections.filter(function (section) {
      return section.getBoundingClientRect().top < line;
    });
    var section =
      window.scrollY < 80 ? stage : reached[reached.length - 1] || stage;
    // It names no chord, so the piano keeps the one from the section beside it.
    if (section === keyPanel) {
      if (current === keyPanel.nextElementSibling) return;
      section = keyPanel.previousElementSibling;
    }
    if (section !== current) enter(section);
  }

  var queued = false;
  window.addEventListener(
    "scroll",
    function () {
      if (queued) return;
      queued = true;
      requestAnimationFrame(function () {
        queued = false;
        follow();
      });
    },
    { passive: true },
  );
  follow();

  dock.addEventListener("focusout", function () {
    requestAnimationFrame(follow);
  });

  dock
    .querySelector("[data-show-example]")
    .addEventListener("click", function () {
      playExample(current);
    });

  // Brings the keyboard straight to the piano, which is last on the page.
  var toPiano = document.querySelector("[data-to-piano]");
  toPiano.addEventListener("click", function () {
    keyboard.focus();
  });
  dock.addEventListener("keydown", function (event) {
    if (event.key === "Escape") toPiano.focus();
  });

  var keySection = document.querySelector("[data-keys]");

  function nameInKey() {
    var best = piano.identify(notesOf(keySection), keySection.dataset.key)[0];
    if (best) {
      piano.renderSymbol(
        keySection.querySelector("[data-example-symbol]"),
        best.symbol,
      );
    }
    return best;
  }

  function chooseKey(key) {
    keySection.dataset.key = key;
    keySection
      .querySelectorAll("button[data-set-key]")
      .forEach(function (button) {
        button.setAttribute(
          "aria-pressed",
          String(button.dataset.setKey === key),
        );
      });
    var best = nameInKey();
    if (best) spoken.textContent = best.academicName;
    playExample(keySection);
  }

  function chooseChord(section, symbol) {
    var notes = piano.voice(symbol);
    section.dataset.notes = notes.join(" ");
    section.querySelectorAll("button[data-chord]").forEach(function (button) {
      button.setAttribute(
        "aria-pressed",
        String(button.dataset.chord === symbol),
      );
    });
    var named = piano.describe(symbol, notes);
    if (named) spoken.textContent = named.academicName;
    piano.renderSymbol(section.querySelector("[data-example-symbol]"), symbol);
    playExample(section);
  }

  // Puts the chord named at the top of the page back on the piano.
  function playStage() {
    if (!staged.length) return;
    yours = !isExample(staged, stage);
    keyboard.set(staged, true);
    enter(stage);
    bar.play();
  }

  // Every chord name on the page plays when you click it. They are not buttons,
  // because the piano bar and the buttons below the text do the same things.
  document.querySelector(".home").addEventListener("click", function (event) {
    var section = event.target.closest(".home > section[data-notes]");
    if (!section) return;
    var key = event.target.closest("[data-set-key]");
    var chord = event.target.closest("[data-chord]");
    if (key) chooseKey(key.dataset.setKey);
    else if (chord) chooseChord(section, chord.dataset.chord);
    else if (!event.target.closest(".sym")) return;
    else if (section === stage) playStage();
    else playExample(section);
  });

  // Catches up with anything pressed before the engine loaded, which it always
  // has by this event.
  document.addEventListener("DOMContentLoaded", function () {
    nameInKey();
    if (current === stage) nameStage(keyboard.get());
    else if (current.dataset.notes) nameTab();
  });
})();
