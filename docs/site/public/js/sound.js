// The piano's sound, which downloads only once someone turns it on.
(function () {
  "use strict";

  // The same layout as tool/site/generate_piano_sound.dart: one recorded note
  // every few keys, each in its own slot after a short silence.
  var FIRST_NOTE = 24;
  var LAST_NOTE = 102;
  var NOTE_STEP = 6;
  var SLOT_SECONDS = 5;
  var LEAD_SECONDS = 0.1;

  var LEVEL = 0.5;
  var DEFAULT_VELOCITY = 90;
  // How long notes last before they fade when nothing says to let go of them: a
  // key pressed on the screen, and a whole chord from the Play button.
  var TAP_SECONDS = 1;
  var CHORD_SECONDS = 1.6;

  // Calls onBlocked when a note can't sound until someone clicks the page.
  function create(onBlocked) {
    var context = null;
    var output = null;
    var loading = null;
    var recording = null;
    // Where the first note really starts, because decoders pad MP3s differently.
    var firstStart = LEAD_SECONDS;
    var on = false;
    var wanted = false;
    var voices = new Map();

    function open() {
      // Otherwise an iPhone's silent switch mutes it.
      if (navigator.audioSession) navigator.audioSession.type = "playback";
      context = new AudioContext({ latencyHint: "interactive" });
      // Keeps big chords from distorting.
      output = new DynamicsCompressorNode(context, {
        threshold: -10,
        knee: 10,
        ratio: 12,
        attack: 0.003,
        release: 0.25,
      });
      // Leaves room for the peaks that get past it.
      output
        .connect(new GainNode(context, { gain: 0.8 }))
        .connect(context.destination);
    }

    function load() {
      loading ??= fetch("/audio/piano.mp3")
        .then(function (response) {
          if (!response.ok) throw new Error("HTTP " + response.status);
          return response.arrayBuffer();
        })
        .then(function (data) {
          return context.decodeAudioData(data);
        })
        .then(function (decoded) {
          recording = decoded;
          var start = decoded.getChannelData(0).findIndex(function (sample) {
            return Math.abs(sample) > 0.005;
          });
          firstStart = start / decoded.sampleRate;
        })
        .catch(function (error) {
          loading = null;
          throw error;
        });
      return loading;
    }

    function fade(voice, start, pace) {
      voice.gain.gain.setTargetAtTime(0, start, pace);
      voice.source.stop(start + pace * 7);
    }

    function release(note) {
      var voice = voices.get(note);
      if (!voice) return;
      voices.delete(note);
      fade(voice, context.currentTime, 0.07);
    }

    function releaseAll() {
      Array.from(voices.keys()).forEach(release);
    }

    function play(note, velocity) {
      if (!on) return;
      if (context.state !== "running") {
        context.resume();
        // Notes from a MIDI keyboard don't unblock sound the way a click does.
        // Left waiting, they would all go off at once.
        var activation = navigator.userActivation;
        if (activation && !activation.hasBeenActive) {
          onBlocked();
          return;
        }
      }
      release(note);
      var nearest =
        FIRST_NOTE + Math.round((note - FIRST_NOTE) / NOTE_STEP) * NOTE_STEP;
      nearest = Math.min(LAST_NOTE, Math.max(FIRST_NOTE, nearest));
      var slot = (nearest - FIRST_NOTE) / NOTE_STEP;
      var source = new AudioBufferSourceNode(context, {
        buffer: recording,
        playbackRate: Math.pow(2, (note - nearest) / 12),
      });
      var gain = new GainNode(context, {
        gain: LEVEL * Math.pow((velocity || DEFAULT_VELOCITY) / 127, 1.5),
      });
      source.connect(gain).connect(output);
      source.start(
        0,
        slot * SLOT_SECONDS + firstStart,
        SLOT_SECONDS - LEAD_SECONDS,
      );
      var voice = { source: source, gain: gain };
      voices.set(note, voice);
      source.onended = function () {
        if (voices.get(note) === voice) voices.delete(note);
      };
    }

    function playFor(note, seconds) {
      play(note);
      var voice = voices.get(note);
      if (voice) fade(voice, context.currentTime + seconds, 0.2);
    }

    return {
      // Until someone clicks the page, the browser may keep the sound blocked.
      turnOn: function () {
        wanted = true;
        if (!context) open();
        context.resume();
        return load().then(function () {
          on = wanted;
        });
      },
      turnOff: function () {
        wanted = false;
        on = false;
        releaseAll();
        setTimeout(function () {
          if (!on) context.suspend();
        }, 600);
      },
      play: play,
      playChord: function (notes) {
        releaseAll();
        notes.forEach(function (note) {
          playFor(note, CHORD_SECONDS);
        });
      },
      release: release,
      resume: function () {
        context.resume();
      },
      tap: function (note) {
        playFor(note, TAP_SECONDS);
      },
    };
  }

  window.WhatChordSound = { create: create };
})();
