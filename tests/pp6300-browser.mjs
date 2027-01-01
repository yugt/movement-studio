import assert from "node:assert/strict";
import { test } from "node:test";
import { chromium } from "playwright";
import { preview } from "vite";

const AT = "?at=2026-03-14T10:08:42&play=0";
const turns = (count) => 2 * Math.PI * count;

// How far a part has turned about z, and whether that is `expected`.
async function angle(page, id) {
  const [, , qz, qw] = await page.evaluate((id) => window.study.pose(id), id);
  return 2 * Math.atan2(qz, qw);
}
const same = (actual, expected, what) =>
  assert.ok(
    Math.abs(Math.sin((actual - expected) / 2)) < 1e-6,
    `${what}: ${actual} is not ${expected}`,
  );

test("pp6300 runs from its state", async (t) => {
  const server = await preview({ preview: { host: "127.0.0.1", port: 0 } });
  t.after(() => server.close());
  const browser = await chromium.launch({
    args: ["--enable-unsafe-swiftshader"],
  });
  t.after(() => browser.close());
  const page = await browser.newPage({
    viewport: { width: 980, height: 700 },
    deviceScaleFactor: 0.5,
  });
  page.setDefaultTimeout(60000);
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (message) => {
    if (message.type() === "error" && /shader|WebGL/i.test(message.text()))
      errors.push(message.text());
  });
  const path = server.resolvedUrls.local[0] + "pp6300/";
  const button = (name) => page.getByRole("button", { name, exact: true });
  const time = page.locator(".watch-time");

  await page.goto(path + AT);
  await page.waitForSelector("watch-stage canvas");
  await page.waitForSelector(".loader", { state: "detached" });
  await page.waitForFunction(() => window.study.pose("hour-hand")?.[2]);
  assert.equal(await time.textContent(), "2026-03-14 10:08:42");
  // Clockwise from twelve.
  same(
    await angle(page, "hour-hand"),
    turns(-(10 + 8.7 / 60) / 12),
    "hour hand",
  );
  same(await angle(page, "minute-hand"), turns(-8.7 / 60), "minute hand");
  same(await angle(page, "fourth-wheel"), turns(-42 / 60), "fourth wheel");
  same(
    await angle(page, "cannon-pinion"),
    await angle(page, "minute-hand"),
    "cannon pinion",
  );

  // One beat turns the 20-tooth escape wheel by half a tooth.
  const escape = await angle(page, "escape-wheel");
  await button("Advance one beat").click();
  await page.waitForFunction((before) => {
    const [, , z, w] = window.study.pose("escape-wheel");
    return Math.abs(Math.sin(Math.atan2(z, w) - before / 2)) > 0.01;
  }, escape);
  same(await angle(page, "escape-wheel"), escape + turns(1 / 40), "one beat");

  await page.getByText("Controls", { exact: true }).click();
  await button("Advance an hour").click();
  await page.waitForFunction(() =>
    document
      .querySelector(".watch-time")
      .textContent.startsWith("2026-03-14 11"),
  );
  same(
    await angle(page, "hour-hand"),
    turns(-(11 * 3600 + 8 * 60 + 42 + 1 / 7) / 43200),
    "an hour on",
  );

  // Running: the speed buttons drive the watch's own time.
  await button("5×").click();
  await page.waitForFunction(
    () =>
      document.querySelector(".watch-time").textContent >=
      "2026-03-14 11:08:50",
  );
  await button("Pause").click();

  await button("Back").click();
  await page.waitForURL(/tab=back/);
  await button("Dial").click();
  await page.waitForURL(/tab=dial/);
  await button("Hide Going").click();
  await button("Show Going").click();

  await button("Exploded").click();
  await page.waitForURL(/tab=exploded/);
  await button("Disassembly").first().click();
  await page.waitForURL(/tab=disassembly/);
  const progress = page.getByLabel("Disassembly step", { exact: true });
  const last = Number(await progress.getAttribute("max"));
  await progress.fill(String(last));
  await page.waitForSelector(".split-mode .step-controls");
  await button("Numbered tray").click();
  await page.waitForSelector(".tray-mode button.number");
  assert.deepEqual(errors, []);
});

const LOW = 8,
  MIDDLE = 9,
  HIGH = 10;

test("pp6300 strikes through its controls", async (t) => {
  const server = await preview({ preview: { host: "127.0.0.1", port: 0 } });
  t.after(() => server.close());
  const browser = await chromium.launch({
    args: ["--enable-unsafe-swiftshader"],
  });
  t.after(() => browser.close());
  const page = await browser.newPage({
    viewport: { width: 980, height: 700 },
    deviceScaleFactor: 0.5,
  });
  page.setDefaultTimeout(90000);
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  const path = server.resolvedUrls.local[0] + "pp6300/";
  const button = (name) => page.getByRole("button", { name, exact: true });

  // Every gong the page hands to the speaker, in order.
  async function open(query) {
    await page.goto(path + query);
    await page.waitForSelector(".loader", { state: "detached" });
    await page.waitForFunction(() => window.study.pose("slide"));
    await page.evaluate(() => {
      const element = customElements.get("watch-audio").prototype;
      const queue = Object.getOwnPropertyDescriptor(element, "queue");
      window.heard = [];
      let last = 0;
      Object.defineProperty(element, "queue", {
        configurable: true,
        set(value) {
          // Each batch once, however many renders still hold it.
          for (const { id, events } of value.batches.toReversed())
            if (id > last) {
              last = id;
              window.heard.push(...events.map((e) => e.clip));
            }
          queue.set.call(this, value);
        },
      });
    });
    await button("Enable sound").click();
    await page.getByText("Controls", { exact: true }).click();
  }
  const heard = () => page.evaluate(() => window.heard);
  const blows = async (count) => {
    await page.waitForFunction((n) => window.heard.length >= n, count);
    // Nothing more comes after the strike.
    await page.waitForTimeout(1500);
    return heard();
  };

  // On demand at 12:59: twelve hours, three quarters, fourteen minutes.
  await open("?at=2026-03-14T12:59:00&play=0");
  await button("5×").click();
  await button("Press the repeater pusher in the crown").click();
  assert.deepEqual(await blows(35), [
    ...Array(12).fill(LOW),
    ...Array(3).fill([HIGH, LOW, MIDDLE]).flat(),
    ...Array(14).fill(HIGH),
  ]);

  // A quarter that passes: ten hours and one quarter in grande sonnerie.
  await open("?at=2026-03-14T10:14:58&play=0&mode=grande");
  await button("Play").click();
  assert.deepEqual(await blows(13), [
    ...Array(10).fill(LOW),
    HIGH,
    LOW,
    MIDDLE,
  ]);

  // Time jumped over is not struck.
  await button("Advance an hour").click();
  await page.waitForTimeout(1500);
  assert.equal((await heard()).length, 13);

  // The date pusher: the 14th is one high-low pair and four single blows.
  await open("?at=2026-03-14T10:08:00&play=0");
  await button("5×").click();
  await button("Press the date pusher").click();
  assert.deepEqual(await blows(6), [HIGH, LOW, HIGH, HIGH, HIGH, HIGH]);

  // The alarm set for 7:00 strikes the time at 6:58 and puts itself off.
  await open("?at=2026-03-14T06:57:58&play=0&mode=grande");
  await button("Off").click();
  await button("5×").click();
  assert.deepEqual(await blows(28), [
    ...Array(6).fill(LOW),
    ...Array(3).fill([HIGH, LOW, MIDDLE]).flat(),
    ...Array(13).fill(HIGH),
  ]);
  await button("Off").waitFor();

  // The slide travels to silence and the mode hand with it.
  const place = () => page.evaluate(() => window.study.pose("slide")[5]);
  const hand = () => angle(page, "mode-hand");
  const from = await place(),
    pointing = await hand();
  await button("Silence").click();
  await page.waitForFunction(
    (y) => Math.abs(window.study.pose("slide")[5] - y) < 1e-3,
    from - 2.3,
  );
  // 223 to 244 degrees clockwise from twelve.
  // Read off the mechanism's cam, whose face is drawn in steps of a degree.
  assert.ok(
    Math.abs((await hand()) - (pointing - turns(21 / 360))) < 1e-3,
    "mode hand",
  );
  assert.deepEqual(errors, []);
});
