// The 9600C page over a fixture of a few parts, so it does not depend on the model.
// Some fixture ids are real ones, which the page's Elm poses.
import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { chromium } from "playwright";
import { preview } from "vite";
import { bake } from "../movements/vc9600c/cad/lib.mjs";

const disc = (zMin, height, radius, bore = 0) => ({
  op: "cylinder",
  x: 0,
  y: 0,
  zMin,
  radius,
  height,
  bore,
});
const bar = (zMin, width, length) => ({
  op: "prism",
  outline: [
    [-width, -1],
    [width, -1],
    [width, length],
    [-width, length],
  ],
  holes: [],
  zMin,
  height: 0.2,
});
const part = (id, group, level, color, solid) => ({
  id,
  name: id,
  module: "Fixture",
  group,
  level,
  color,
  solid,
});
const fixture = {
  layout: { caseRadius: 22.5 },
  fits: [],
  parts: [
    part("hand", "Hands", 3, 0xe3c27e, bar(12, 0.6, 14)),
    part("test-dial", "Dial", 2, 0xdcdbd6, disc(10.4, 0.4, 17, 0.5)),
    part("case_crown", "Case", 1, 0xd6dadf, {
      ...disc(2.2, 4, 2),
      x: 24,
    }),
    part("back-sky-disc", "Back", 0, 0xb9bdc2, bar(-0.5, 1.5, 12)),
  ],
};

for (const [device, viewport] of [
  ["desktop", { width: 1040, height: 760 }],
  ["phone", { width: 390, height: 844 }],
]) {
  test("9600C page on a " + device, async (t) => {
    const dir = mkdtempSync(join(tmpdir(), "vc9600c-page-"));
    t.after(() => rmSync(dir, { recursive: true }));
    const { problems } = await bake(fixture, {
      out: dir,
      cache: join(dir, "cache"),
      log: () => {},
    });
    assert.deepEqual(problems, []);
    const server = await preview({
      configFile: false,
      root: "movements/vc9600c",
      build: { outDir: "dist/site" },
      preview: { host: "127.0.0.1", port: 0 },
    });
    t.after(() => server.close());
    const browser = await chromium.launch({
      executablePath: process.env.CHROMIUM_PATH,
      args: ["--enable-unsafe-swiftshader"],
    });
    t.after(() => browser.close());
    const page = await browser.newPage({ viewport, deviceScaleFactor: 0.6 });
    page.setDefaultTimeout(60000);
    await page.route("**/cad-nominal.*", (route) => {
      const file = new URL(route.request().url()).pathname.split("/").at(-1);
      return route.fulfill({ body: readFileSync(join(dir, file)) });
    });
    const errors = [];
    page.on("pageerror", (e) => errors.push(e.message));
    page.on("console", (e) => {
      if (e.type() === "error" && /shader|WebGL/i.test(e.text()))
        errors.push(e.text());
    });
    const button = (name) => page.getByRole("button", { name, exact: true });
    const stage = async () => {
      await page.waitForTimeout(600);
      return page.locator("watch-stage").screenshot();
    };

    await page.goto(server.resolvedUrls.local[0] + "?tab=back");
    await page.waitForSelector("watch-stage canvas");
    await button("Pause").click();
    const date = page.getByLabel("Date and time in Geneva");
    await date.fill("2030-01-01T12:00");
    assert.equal(await date.inputValue(), "2030-01-01T12:00");
    const winter = await stage();
    await date.fill("2030-01-01T18:00");
    assert.notDeepEqual(await stage(), winter, "the sky disc did not turn");

    await button("Play").click();
    await button("Chronograph start or stop").click();
    await button("Split seconds").getByText("Split").waitFor();
    await button("Split seconds").click();
    await button("Split seconds").getByText("Release").waitFor();
    const pusher = button("Chronograph start or stop");
    await pusher.getByText("Stop").click();
    await pusher.getByText("Reset").click();
    await pusher.getByText("Start").waitFor();
    await button("Split seconds").click();
    await button("Split seconds").getByText("Split").waitFor();
    await button("Hours only").click();
    await button("Strike the time").click();
    await button("Sound").click();
    await button("Wind fully").click();

    await button("Dial").click();
    await page.waitForURL("**?tab=dial");
    if (device === "phone") await button("Toggle side panel").click();
    await button("Hide Hands").click();
    await button("Show Hands").click();
    if (device === "phone") await button("Toggle side panel").click();
    await button("Exploded").first().click();
    await page.waitForURL("**?tab=exploded");
    await page.getByLabel("Separation", { exact: true }).fill("45");
    if (device === "phone")
      await page
        .locator(".assembly-switch button", { hasText: "tray" })
        .click();
    else
      await page
        .locator("aside")
        .getByRole("button", { name: "Numbered tray" })
        .click();
    await page.locator("#labels .number").nth(1).click();
    await page.waitForURL("**?tab=disassembly");
    const step = page.getByLabel("Disassembly step", { exact: true });
    assert.equal(await step.inputValue(), "2");
    await button("Next part").click();
    await page.waitForFunction(
      () =>
        document.querySelector('[aria-label="Disassembly step"]').value === "3",
    );
    assert.deepEqual(errors, []);
  });
}
