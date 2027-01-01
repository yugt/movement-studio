import assert from "node:assert/strict";
import { test } from "node:test";
import { gongs } from "../src/chime.js";
import { gongSample, notes, play } from "../src/strike-sound.js";

// Strength of one frequency in a signal.
function strength(pcm, rate, f) {
  let re = 0;
  let im = 0;
  for (let i = 0; i < rate; i++) {
    re += pcm[i] * Math.cos((2 * Math.PI * f * i) / rate);
    im += pcm[i] * Math.sin((2 * Math.PI * f * i) / rate);
  }
  return Math.hypot(re, im);
}

test("each gong rings its own note without clipping", () => {
  const rate = 24000;
  notes.forEach((note, i) => {
    const pcm = gongSample(rate, i + 1);
    assert.ok(pcm.every((x) => Math.abs(x) < 1));
    const heard = notes.map((f) => strength(pcm, rate, f));
    assert.equal(heard.indexOf(Math.max(...heard)), i);
    assert.ok(strength(pcm, rate, note) > 100);
  });
});

test("blows are scheduled from the start time", () => {
  const started = [];
  const context = {
    sampleRate: 8000,
    currentTime: 10.5,
    createBuffer: () => ({ copyToChannel() {} }),
    createBufferSource: () => ({
      connect() {},
      start(at) {
        started.push(at);
      },
      stop() {},
    }),
  };
  const blows = [0.2, 1, 2].map((time) => ({ time, hammer: 4 }));
  play(blows, 10, context)();
  assert.deepEqual(started, [11, 12]);
});

test("the animation gets the audio epoch, including the scheduling lead", (t) => {
  let click, chime, audioStart;
  const epochs = [];
  t.mock.method(Date, "now", () => 1700000000000);
  globalThis.document = { addEventListener: (_, handler) => (click = handler) };
  globalThis.window = globalThis;
  globalThis.AudioContext = class {
    currentTime = 10;
    sampleRate = 8000;
    async resume() {}
    createGain() {
      return { gain: {}, connect() {} };
    }
    createBuffer() {
      return { copyToChannel() {} };
    }
    createBufferSource() {
      return {
        connect() {},
        start(at) {
          audioStart = at;
        },
      };
    }
  };
  t.after(() => {
    delete globalThis.AudioContext;
    delete globalThis.window;
    delete globalThis.document;
  });
  gongs({
    ports: {
      sound: { subscribe() {} },
      chime: {
        subscribe(handler) {
          chime = handler;
        },
      },
      strikeStarted: {
        send(epoch) {
          epochs.push(epoch);
        },
      },
    },
  });
  const blows = [{ time: 1, hammer: 4 }];
  chime(blows);
  click({ target: { closest: () => true } });
  chime(blows);
  assert.deepEqual(epochs, [1700000000000, 1700000000050]);
  assert.equal(audioStart, 11.05);
});
