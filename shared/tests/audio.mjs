import assert from "node:assert/strict";
import { test } from "node:test";
import { gongSample, tickSample } from "../renderer/audio.js";

test("tick and tock have distinct, short, unclipped impacts", () => {
  const profile = { pitch: 1, decay: 1 };
  for (const rate of [44100, 48000]) {
    for (const contact of [0, 1, 2]) {
      const tick = tickSample(rate, contact, 0, profile);
      assert.notDeepEqual(tick, tickSample(rate, contact, 1, profile));
      assert.ok(tick.every((sample) => Math.abs(sample) < 1));
      assert.ok(tick.some((sample) => Math.abs(sample) > 0.2));
      assert.ok(tick.slice(-100).every((sample) => Math.abs(sample) < 0.001));
    }
  }
});

test("a gong rings long, dies away and does not clip", () => {
  const pcm = gongSample(48000, 880);
  assert.ok(pcm.every((sample) => Math.abs(sample) < 1));
  assert.ok(pcm.slice(0, 4800).some((sample) => Math.abs(sample) > 0.4));
  assert.ok(pcm.slice(24000, 28800).some((sample) => Math.abs(sample) > 0.05));
  assert.ok(pcm.slice(-100).every((sample) => Math.abs(sample) < 0.001));
  assert.notDeepEqual(pcm, gongSample(48000, 988));
});
