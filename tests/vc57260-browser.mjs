import assert from "node:assert/strict";
import { test } from "node:test";
import { chromium } from "playwright";
import { preview } from "vite";

async function open(t, options) {
  const server = await preview({
    configFile: false,
    root: "movements/vc57260",
    build: { outDir: "dist/site" },
    preview: { host: "127.0.0.1", port: 0 },
  });
  t.after(() => server.close());
  const browser = await chromium.launch({
    args: ["--enable-unsafe-swiftshader"],
  });
  t.after(() => browser.close());
  const page = await browser.newPage(options);
  page.setDefaultTimeout(60000);
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (e) => {
    if (e.type() === "error" && /shader|WebGL/i.test(e.text()))
      errors.push(e.text());
  });
  return { page, errors, home: server.resolvedUrls.local[0] };
}

test("the 57260 parts viewer peels, explodes and steps through the watch", async (t) => {
  const { page, errors, home } = await open(t, {
    viewport: { width: 1040, height: 760 },
    deviceScaleFactor: 0.6,
  });
  const button = (name) => page.getByRole("button", { name, exact: true });
  await page.goto(home + "parts.html");
  await page.waitForSelector("watch-stage canvas");
  assert.equal(await page.locator("aside .row").count(), 152);
  assert.equal(
    await page.locator("a.masthead").evaluate((a) => a.href),
    new URL("../", home + "parts.html").href,
  );

  await button("Case, bezels and push-pieces").click();
  await button("Show Front dial").waitFor();
  await button("Show Rear dial").waitFor();
  await button("Flip movement").click();
  await page.waitForURL("**?tab=back");
  await button("Show Front dial").waitFor();

  await button("Exploded").click();
  await page.waitForURL("**?tab=exploded");
  await page
    .locator("aside")
    .getByRole("button", { name: "Numbered tray" })
    .click();
  const numbers = page.locator("#labels .number");
  await numbers.nth(150).waitFor();
  assert.equal(await numbers.count(), 151);

  // On a phone the tray scrolls instead of squeezing 38 rows into one screen.
  await page.setViewportSize({ width: 390, height: 800 });
  await page.waitForFunction(
    () => document.querySelector("#labels .number").offsetHeight > 60,
  );
  await page.setViewportSize({ width: 1040, height: 760 });

  // Any member of a grouped removal leads to its step.
  await page.getByRole("button", { name: /Pawl 3$/ }).click();
  await page.waitForURL("**?tab=disassembly");
  await page.waitForFunction(
    () =>
      document.querySelector(".step-controls strong")?.textContent ===
      "Trip lever and pawl",
  );
  const progress = page.getByLabel("Disassembly step", { exact: true });
  assert.equal(await progress.getAttribute("max"), "146");
  await progress.fill("146");
  await page.waitForFunction(
    () =>
      document.querySelector(".step-controls strong")?.textContent ===
      "Main plate, bridges and fixed parts",
  );
  assert.ok(await button("Next part").isDisabled());
  assert.deepEqual(errors, []);
});

test("the running 57260 page still starts and changes its view", async (t) => {
  const { page, errors, home } = await open(t, {
    viewport: { width: 320, height: 320 },
    deviceScaleFactor: 0.5,
  });
  await page.goto(home);
  await page.waitForFunction(() => window.info?.frames > 1);
  const back = page.getByRole("button", { name: "Back", exact: true });
  await back.click();
  await page.waitForSelector('button[aria-label="Back"][aria-pressed="true"]');
  await page.getByRole("link", { name: "Part by part", exact: true }).click();
  await page.waitForURL("**/parts.html*");
  await page.waitForSelector("watch-stage canvas");
  assert.deepEqual(errors, []);
});
