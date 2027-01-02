// Exercise the actual CAD bundle shipped with the 9600C page.
import assert from "node:assert/strict";
import { test } from "node:test";
import { chromium } from "playwright";
import { preview } from "vite";

for (const [device, viewport] of [
  ["desktop", { width: 1040, height: 760 }],
  ["phone", { width: 390, height: 844 }],
]) {
  test("9600C page on a " + device, async (t) => {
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
    const errors = [];
    page.on("pageerror", (e) => errors.push(e.message));
    page.on("console", (e) => {
      if (e.type() === "error" && /shader|WebGL/i.test(e.text()))
        errors.push(e.text());
    });
    const button = (name) => page.getByRole("button", { name, exact: true });
    const stage = async () => {
      await page.waitForTimeout(600);
      return page.locator("watch-stage canvas").screenshot();
    };

    // The picture with everything drawn, and with the unseen parts left out,
    // must be one.
    const sameWithout = async (what) => {
      const viewport = page.locator("watch-stage");
      const draw = async (whole) => {
        await viewport.evaluate((host, whole) => {
          host.toggleAttribute("data-whole", whole);
          host.dispatchEvent(new WheelEvent("wheel", { deltaY: 0 }));
        }, whole);
        return stage();
      };
      const everything = await draw(true);
      assert.equal(await viewport.getAttribute("data-culled"), null, what);
      await draw(false);
      const seen = await draw(false);
      const left = Number(await viewport.getAttribute("data-culled"));
      assert.ok(left > 100, `${what}: only ${left} parts left out`);
      // not deepEqual: its report of two unlike pictures runs out of memory
      assert.ok(seen.equals(everything), what);
    };

    const manifest = page.waitForResponse(/cad-nominal\.json/);
    await page.goto(server.resolvedUrls.local[0]);
    const { parts } = await (await manifest).json();
    const ids = new Set(parts.map((part) => part.id));
    assert.ok(ids.size >= 854, "partial CAD bundle");
    for (const id of [
      "date-hand",
      "back-sky-disc",
      "case_pusher_upper",
      "tourbillon-cage-pinion",
      "chrono-coupling-1",
      "astro.cal-date-arbor",
    ])
      assert.ok(ids.has(id), `missing ${id}`);
    await page.waitForSelector("watch-stage canvas");
    await button("Pause").click();
    assert.equal(await page.locator("aside").isVisible(), false);
    const bounds = await page.locator("watch-stage").boundingBox();
    assert.ok(
      bounds.width >= viewport.width - 2 &&
        bounds.height >= viewport.height - 80,
    );
    await button("Back").click();
    await page.getByRole("link", { name: "Part by part" }).click();
    await page.waitForURL("**/parts.html?tab=back");
    await page.waitForSelector("watch-stage canvas");
    await button("Pause").click();
    const date = page.getByLabel("Date and time in Geneva");
    await date.fill("2030-01-01T12:00");
    assert.equal(await date.inputValue(), "2030-01-01T12:00");
    const winter = await stage();
    await date.fill("2030-01-01T18:00");
    assert.notDeepEqual(await stage(), winter, "the sky disc did not turn");
    // While the watch is still: a strike would move parts between the pictures.
    await sameWithout("back");
    await button("Dial").click();
    await page.waitForURL("**?tab=dial");
    const panel = async () => {
      if (device === "phone") await button("Toggle side panel").click();
    };
    for (const layer of ["Hands", "Case"]) {
      await panel();
      await button("Hide " + layer).click();
      await panel();
      await sameWithout("dial without " + layer);
      await panel();
      await button("Show " + layer).click();
      await panel();
    }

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
    await button("Wind fully").click();
    assert.equal(await button("Sound").getAttribute("aria-pressed"), "false");
    await button("Sound").click();
    await page.locator('[aria-label="Sound"][aria-pressed="true"]').waitFor();
    await button("Strike the time").click();
    await page.locator('[aria-label="Wind fully"]:disabled').waitFor();
    await button("Pause").click();

    await button("Dial").click();
    await page.waitForURL("**?tab=dial");
    if (device === "phone") await button("Toggle side panel").click();
    // the strap has no layer of its own: it goes with the case
    await button("Hide Case").waitFor();
    assert.equal(await button("Hide Strap").count(), 0);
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
    if (device === "phone") await button("Toggle side panel").click();
    const facts = page.locator(".part-facts");
    await facts.getByText(parts[1].name, { exact: true }).waitFor();
    await facts.getByText(parts[1].evidence, { exact: true }).waitFor();
    await facts.getByText(parts[1].source, { exact: true }).waitFor();
    if (device === "phone") await button("Toggle side panel").click();
    await button("Next part").click();
    await page.waitForFunction(
      () =>
        document.querySelector('[aria-label="Disassembly step"]').value === "3",
    );
    assert.deepEqual(errors, []);
  });
}
