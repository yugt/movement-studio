import assert from "node:assert/strict";
import { test } from "node:test";
import { gongSample, tickSample, unheard } from "../renderer/audio.js";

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

test("hits queued between two renders are all played, once and in order", () => {
  const batch = (id, ...clips) => ({
    id,
    events: clips.map((clip) => ({ clip })),
  });
  const clips = (batches, heard) =>
    unheard(batches, heard).map(({ clip }) => clip);
  assert.deepEqual(
    clips([batch(3, 8), batch(2, 9, 8), batch(1, 9)], 1),
    [9, 8, 8],
  );
  assert.deepEqual(clips([batch(3, 8), batch(2, 9)], 3), []);
});
