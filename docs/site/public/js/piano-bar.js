// The controls above the piano, which turn on its sound and connect a MIDI
// keyboard. Neither starts on its own: sound is off on every visit, and only
// the button makes the browser ask about MIDI.
(function () {
  "use strict";

  // A chord's notes never land at exactly the same moment, and fingers never
  // lift together. Waiting this long keeps half-played chords off the screen.
  var CHORD_MS = 30;
  var UNFINISHED_MS = 150;

  function attach(bar, element, keyboard) {
    var sound = attachSound(bar.querySelector("[data-sound]"));

    element.addEventListener("click", function (event) {
      var key = event.target.closest("button");
      if (!key) return;
      var note = +key.dataset.note;
      if (keyboard.lit().includes(note)) sound.tap(note);
      else sound.release(note);
    });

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

  function attachSound(button) {
    var sound = window.WhatChordSound.create();
    var label = button.querySelector("[data-sound-label]");
    var state = "off";

    function show(next, text) {
      state = next;
      button.dataset.state = next;
      label.textContent = text;
    }

    button.addEventListener("click", function () {
      if (state === "loading") return;
      if (state === "on") {
        sound.turnOff();
        show("off", "Sound off");
        return;
      }
      show("loading", "Loading");
      sound.turnOn().then(
        function () {
          show("on", "Sound on");
        },
        function () {
          show("off", "Couldn’t load sound");
        },
      );
    });
    return sound;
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

  window.WhatChordPianoBar = { attach: attach };
})();
