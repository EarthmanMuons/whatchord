// Reads MIDI keyboards, in browsers that can.
(function () {
  "use strict";

  // Ports that computers list even with no keyboard plugged in. They can still
  // carry notes from another program.
  var BUILT_IN = /^(midi through|network|iac driver)/i;

  // Follows which notes are sounding: keys that are down, and keys let go while
  // a sustain pedal is down. Each channel of each port has its own keys, so
  // letting go of a note on one keyboard doesn't end it on another. Any pedal
  // holds them all, because it can be a device of its own, and some keyboards
  // send it on a different channel than their notes.
  function createTracker(handlers) {
    var pressed = new Map();
    var sustained = new Map();
    var pedals = new Set();

    function sounding() {
      var keys = [...pressed.values(), ...sustained.values()];
      var notes = keys.map(function (key) {
        return key.note;
      });
      return Array.from(new Set(notes)).sort(function (a, b) {
        return a - b;
      });
    }

    // Makes a change that can only end notes, then reports the ones it ended.
    function end(change) {
      var before = sounding();
      change();
      var after = sounding();
      var ended = before.filter(function (note) {
        return !after.includes(note);
      });
      if (ended.length) handlers.stop(ended, after);
    }

    function press(id, key, velocity) {
      pressed.set(id, key);
      sustained.delete(id);
      handlers.start(key.note, velocity, sounding());
    }

    function letGo(id) {
      end(function () {
        var key = pressed.get(id);
        if (key && pedals.size) sustained.set(id, key);
        pressed.delete(id);
      });
    }

    function liftPedal(port) {
      end(function () {
        pedals.delete(port);
        if (!pedals.size) sustained.clear();
      });
    }

    // Ends one channel's notes, or the whole port's without a channel.
    function endNotes(port, channel) {
      end(function () {
        [pressed, sustained].forEach(function (keys) {
          keys.forEach(function (key, id) {
            if (key.port !== port) return;
            if (channel === undefined || key.channel === channel) {
              keys.delete(id);
            }
          });
        });
      });
    }

    function receive(port, data) {
      var kind = data[0] & 0xf0;
      var channel = data[0] & 0x0f;
      var id = [port, channel, data[1]].join(" ");
      if (kind === 0x90 && data[2] > 0) {
        press(id, { port: port, channel: channel, note: data[1] }, data[2]);
      } else if (kind === 0x80 || kind === 0x90) letGo(id);
      else if (kind === 0xb0 && data[1] === 64) {
        if (data[2] >= 64) pedals.add(port);
        else liftPedal(port);
      }
      // All Sound Off, and the messages that also mean All Notes Off.
      else if (kind === 0xb0 && (data[1] === 120 || data[1] >= 123)) {
        endNotes(port, channel);
      }
    }

    return {
      // A keyboard that was unplugged never lets go of its keys.
      forget: function (port) {
        endNotes(port);
        liftPedal(port);
      },
      receive: receive,
    };
  }

  function supported() {
    return "requestMIDIAccess" in navigator;
  }

  // Looks up an earlier answer without asking for a new one. Gives "granted",
  // "denied", or "prompt".
  function permission() {
    if (!navigator.permissions) return Promise.resolve("prompt");
    return navigator.permissions.query({ name: "midi" }).then(
      function (status) {
        return status.state;
      },
      function () {
        return "prompt";
      },
    );
  }

  // "Minilab3 MIDI" is the keyboard's name with the port's added.
  function nameOf(input) {
    return (input.name || "MIDI keyboard").replace(/\s+midi(\s*\d+)?$/i, "");
  }

  // Stops listening to the last connection, so a new one can't double its notes.
  var disconnect = function () {};

  // Whether the browser answers when asked to open some keyboards. Firefox can
  // list ones that it can't open, and then it never says so.
  function answers(inputs) {
    if (!inputs.length) return Promise.resolve(true);
    function yes() {
      return true;
    }
    var opening = inputs.map(function (input) {
      return input.open();
    });
    return Promise.race([
      Promise.race(opening).then(yes, yes),
      new Promise(function (resolve) {
        setTimeout(resolve, 2000, false);
      }),
    ]);
  }

  // Makes the browser ask for permission, unless it already has it. Calls
  // handlers.keyboard with the keyboard's name, or null if there isn't one, now
  // and whenever that changes, or handlers.noAnswer if none of them open. One
  // keyboard can have several ports, and only playing it shows which one it
  // uses, so this listens to them all.
  function connect(handlers) {
    return navigator.requestMIDIAccess().then(function (access) {
      var tracker = createTracker(handlers);
      var known = [];
      var shown;
      var replaced = false;

      function show(input) {
        var id = input ? input.id : null;
        if (id === shown) return;
        shown = id;
        handlers.keyboard(input ? nameOf(input) : null);
      }

      function listen(input) {
        input.onmidimessage = function (event) {
          if ((event.data[0] & 0xf0) === 0x90) show(input);
          tracker.receive(input.id, event.data);
        };
      }

      function pluggedIn() {
        return Array.from(access.inputs.values()).filter(function (input) {
          return input.state === "connected";
        });
      }

      function refresh() {
        var inputs = pluggedIn();
        var ids = inputs.map(function (input) {
          return input.id;
        });
        known
          .filter(function (id) {
            return !ids.includes(id);
          })
          .forEach(tracker.forget);
        known = ids;
        inputs.forEach(listen);
        if (ids.includes(shown)) return;
        show(
          inputs.find(function (input) {
            return !BUILT_IN.test(input.name);
          }),
        );
      }

      disconnect();
      disconnect = function () {
        replaced = true;
        access.onstatechange = null;
        access.inputs.forEach(function (input) {
          input.onmidimessage = null;
        });
        known.forEach(tracker.forget);
      };
      return answers(pluggedIn()).then(function (answered) {
        if (replaced) return;
        if (!answered) {
          handlers.noAnswer();
          return;
        }
        access.onstatechange = refresh;
        refresh();
      });
    });
  }

  window.WhatChordMidi = {
    connect: connect,
    createTracker: createTracker,
    permission: permission,
    supported: supported,
  };
})();
