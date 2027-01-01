// The controls above the piano, which turn on its sound and connect a MIDI
// keyboard. Neither starts on its own: every visit to the site begins with the
// sound off, and only the button makes the browser ask about MIDI.
(function () {
  "use strict";

  // A chord's notes never land at exactly the same moment, and fingers never
  // lift together. Waiting this long keeps half-played chords off the screen.
  var CHORD_MS = 30;
  var UNFINISHED_MS = 150;
  var SOUND_KEY = "whatchord.sound";

  function attach(bar, element, keyboard) {
    var sound = attachSound(
      bar.querySelector("[data-sound]"),
      element,
      keyboard,
    );

    // Plays the chord that has its name up. CSS hides it while sound is off.
    var playButton = bar.querySelector("[data-play]");
    playButton.addEventListener("click", play);
    function checkNotes() {
      playButton.disabled = !keyboard.get().length;
    }
    element.addEventListener("noteschange", checkNotes);
    checkNotes();

    attachMidi(bar.querySelector("[data-midi]"), keyboard, sound);

    // The keys blink too, because the chord may be lit already with sound off.
    // A chord whose keys you let go of on a MIDI keyboard lights up again.
    function play() {
      if (!keyboard.lit().length) keyboard.set(keyboard.get(), true);
      keyboard.strike();
      sound.playChord(keyboard.get());
    }

    return { play: play };
  }

  // Turns the piano's sound on and off, and plays the keys you press on it.
  function attachSound(button, element, keyboard) {
    var sound = window.WhatChordSound.create(function () {
      if (state === "on") show("blocked", "Click for sound");
    });
    var label = button.querySelector("[data-sound-label]");
    var state = "off";

    function show(next, text) {
      state = next;
      button.dataset.state = next;
      label.textContent = text;
    }

    function turnOn() {
      return sound.turnOn().catch(function () {
        remember(false);
        show("failed", "Couldn’t load sound");
      });
    }

    function turnOff() {
      sound.turnOff();
      show("off", "Sound off");
    }

    // The recording is usually saved by now, so don't flash up "Loading".
    function carryOn() {
      show("on", "Sound on");
      turnOn();
    }

    button.addEventListener("click", function () {
      if (state === "loading" || state === "blocked") return;
      remember(state !== "on");
      if (state === "on") {
        turnOff();
        return;
      }
      show("loading", "Loading");
      turnOn().then(function () {
        if (state === "loading") show("on", "Sound on");
      });
    });

    // Any click or key press unblocks the sound, this button's included.
    ["click", "keydown"].forEach(function (type) {
      document.addEventListener(type, function () {
        if (state !== "blocked") return;
        sound.resume();
        show("on", "Sound on");
      });
    });

    element.addEventListener("click", function (event) {
      var key = event.target.closest("button");
      if (!key) return;
      var note = +key.dataset.note;
      if (keyboard.lit().includes(note)) sound.tap(note);
      else sound.release(note);
    });

    if (!saved("sessionStorage").tab || !followedLink()) remember(false);
    if (saved("sessionStorage").on) carryOn();

    // Going back can bring up the page as you left it, from before you changed
    // the sound on another one. Firefox brings back its session storage too, so
    // look for a later choice from this tab.
    window.addEventListener("pageshow", function (event) {
      if (!event.persisted || state === "loading") return;
      var own = saved("sessionStorage");
      var latest = saved("localStorage");
      var on = latest.tab === own.tab ? latest.on : own.on;
      remember(on);
      if (on && state !== "on") carryOn();
      else if (!on && state !== "off") turnOff();
    });

    return sound;
  }

  // Sound stays on while you follow links around the site. It starts off again
  // in a new tab, after a reload, or when you arrive from somewhere else.
  // Reloading keeps the old referrer, so that alone can't tell.
  function followedLink() {
    var visit = performance.getEntriesByType("navigation")[0];
    if (!visit || visit.type === "back_forward") return Boolean(visit);
    return (
      visit.type === "navigate" &&
      document.referrer.startsWith(location.origin + "/")
    );
  }

  // Storage can be unavailable in private browsing or restricted contexts.
  function saved(storage) {
    try {
      return JSON.parse(window[storage].getItem(SOUND_KEY)) || {};
    } catch {
      return {};
    }
  }

  function remember(on) {
    var tab = saved("sessionStorage").tab;
    var choice = JSON.stringify({ tab: tab || Math.random(), on: on });
    try {
      sessionStorage.setItem(SOUND_KEY, choice);
      // A new tab has no earlier pages that need to know.
      if (tab) localStorage.setItem(SOUND_KEY, choice);
    } catch {
      // The sound still works on this page.
    }
  }

  function attachMidi(area, keyboard, sound) {
    var midi = window.WhatChordMidi;
    var piano = window.WhatChordPiano;
    var button = area.querySelector("[data-midi-connect]");
    var label = area.querySelector("[data-midi-label]");
    var note = area.querySelector("[data-midi-note]");
    var status = area.querySelector("[data-midi-status]");
    // Firefox asks by offering to install an add-on, and with no keyboard
    // plugged in, it refuses without asking.
    var isFirefox = /firefox/i.test(navigator.userAgent);
    // On a Mac, Firefox loses MIDI until it restarts once about five seconds
    // pass with no keyboard open. That happens when you close its last MIDI tab,
    // or take that long to allow MIDI.
    var canLoseKeyboards = isFirefox && /mac/i.test(navigator.userAgent);
    var retrying = false;

    if (!midi.supported()) {
      area.querySelector("[data-midi-app]").hidden = false;
      return;
    }

    function say(text, connected) {
      status.textContent = text;
      status.classList.toggle("is-connected", Boolean(connected));
    }

    function offer() {
      button.hidden = false;
      if (!isFirefox) return;
      note.hidden = false;
      button.setAttribute("aria-describedby", note.id);
    }

    function finish(text, connected) {
      var hadFocus = document.activeElement === button;
      button.hidden = true;
      say(text, connected);
      if (hadFocus) status.focus();
    }

    function retry(reason) {
      button.hidden = false;
      label.textContent = "Try again";
      say(reason);
    }

    function connect() {
      return midi
        .connect({
          keyboard: function (name) {
            if (!name) {
              // Firefox needs asking again after one is plugged in.
              retry(
                retrying && canLoseKeyboards
                  ? "Plugged in? Restart your browser."
                  : "No keyboard plugged in.",
              );
              return;
            }
            retrying = false;
            finish(name, true);
          },
          noAnswer: function () {
            if (canLoseKeyboards) finish("Restart your browser to connect.");
            else retry("Couldn’t connect. Is another app using it?");
          },
          start: start,
          stop: stop,
        })
        .catch(function () {
          return midi.permission().then(function (answer) {
            retry(
              answer === "denied"
                ? "MIDI is blocked in site settings."
                : !isFirefox
                  ? "MIDI wasn’t allowed."
                  : retrying
                    ? "Plugged in? Restart your browser."
                    : "Not connected. Plug in your keyboard and allow MIDI.",
            );
          });
        });
    }

    button.addEventListener("click", function () {
      note.hidden = true;
      button.removeAttribute("aria-describedby");
      retrying = label.textContent === "Try again";
      label.textContent = "Waiting for your browser";
      say("");
      connect();
    });

    midi.permission().then(function (answer) {
      if (answer === "granted") connect();
      else offer();
    });

    var settling = null;
    // Notes that were just played and have no name on the screen yet.
    var unnamed = null;

    function settle(notes, delay) {
      clearTimeout(settling);
      settling = setTimeout(function () {
        unnamed = null;
        keyboard.name(notes);
      }, delay);
    }

    function start(pressed, velocity, notes) {
      sound.play(pressed, velocity);
      keyboard.hold(notes);
      unnamed = notes;
      settle(notes, piano.isChord(notes) ? CHORD_MS : UNFINISHED_MS);
    }

    // The last name stays up after you let go. So does a chord's while you are
    // still letting go of it.
    function stop(ended, notes) {
      ended.forEach(sound.release);
      keyboard.hold(notes);
      clearTimeout(settling);
      if (unnamed && (piano.isChord(unnamed) || !notes.length)) {
        keyboard.name(unnamed);
        unnamed = null;
      }
      if (!notes.length) return;
      var held = unnamed || keyboard.get();
      if (piano.isChord(notes) || !piano.isChord(held)) {
        settle(notes, UNFINISHED_MS);
      }
    }
  }

  window.WhatChordPianoBar = { attach: attach, attachSound: attachSound };
})();
