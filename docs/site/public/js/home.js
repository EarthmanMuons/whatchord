// The home page plays its own examples: each section lights its chord on the
// piano as you reach it, and the piano names whatever you press.
(function () {
  "use strict";

  var piano = window.WhatChordPiano;
  var dock = document.querySelector("[data-home-dock]");
  var dockSymbol = dock.querySelector("[data-dock-symbol]");
  var stage = document.querySelector(".stage");
  var sections = Array.from(document.querySelectorAll(".home > section"));
  var spoken = document.querySelector("[data-spoken]");
  var current = null;
  // Set once you play something, so scrolling does not take it away.
  var yours = false;

  var keyboard = piano.create(dock.querySelector("[data-piano]"), play);

  function notesOf(section) {
    return section.dataset.notes.split(" ").map(Number);
  }

  function isExample(notes, section) {
    var example = notesOf(section);
    return (
      notes.length === example.length &&
      example.every(function (note) {
        return notes.includes(note);
      })
    );
  }

  function nameStage(notes) {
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
        : window.whatchordReady
          ? "Keep going, three notes or more"
          : "Loading chord names…";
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

  function enter(section) {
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
      showExample(current);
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

  keySection.addEventListener("click", function (event) {
    var button = event.target.closest("[data-set-key]");
    if (!button) return;
    keySection.dataset.key = button.dataset.setKey;
    keySection.querySelectorAll("[data-set-key]").forEach(function (other) {
      other.setAttribute("aria-pressed", String(other === button));
    });
    var best = nameInKey();
    if (best) spoken.textContent = best.academicName;
    showExample(keySection);
  });

  // Catches up with anything pressed before the engine loaded, which it always
  // has by this event.
  document.addEventListener("DOMContentLoaded", function () {
    nameInKey();
    if (current === stage) nameStage(keyboard.get());
    else if (current.dataset.notes) nameTab();
  });

  document
    .querySelector(".scale-chords")
    .addEventListener("click", function (event) {
      var button = event.target.closest("[data-chord]");
      if (!button) return;
      var section = button.closest("section");
      var notes = piano.voice(button.dataset.chord);
      section.dataset.notes = notes.join(" ");
      event.currentTarget
        .querySelectorAll("[data-chord]")
        .forEach(function (other) {
          other.setAttribute("aria-pressed", String(other === button));
        });
      var named = piano.describe(button.dataset.chord, notes);
      if (named) spoken.textContent = named.academicName;
      piano.renderSymbol(
        section.querySelector("[data-example-symbol]"),
        button.dataset.chord,
      );
      showExample(section);
    });
})();
