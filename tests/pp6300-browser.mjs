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
