// Writes public/cover.webp (920 x 920) from a render of the built page, the dial at the time of the press
// pictures. Run `npm run build -w vc9600c` first; CHROMIUM_PATH names another Chromium than Playwright's.
import { writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { chromium } from "playwright";
import { preview } from "vite";

const root = resolve(import.meta.dirname, "..");
const size = 920;

const server = await preview({
  configFile: false,
  root,
  build: { outDir: "dist/site" },
  preview: { host: "127.0.0.1", port: 0 },
});
const browser = await chromium.launch({
  executablePath: process.env.CHROMIUM_PATH,
  args: ["--enable-unsafe-swiftshader"],
});
try {
  const page = await browser.newPage({
    viewport: { width: size, height: size },
  });
  page.setDefaultTimeout(180000);
  await page.goto(server.resolvedUrls.local[0] + "?tab=dial");
  await page.waitForSelector("watch-stage canvas");
  await page.getByRole("button", { name: "Pause", exact: true }).click();
  await page.getByLabel("Date and time in Geneva").fill("2025-08-29T10:10");
  await page.getByRole("button", { name: "Focus view", exact: true }).click();
  await page.getByRole("button", { name: "Zoom in", exact: true }).click();
  await page.addStyleTag({
    content:
      "body * { visibility: hidden } watch-stage, watch-stage * { visibility: visible }",
  });
  await page.waitForTimeout(5000);
  const png = await page.screenshot();
  const webp = await page.evaluate(async (data) => {
    const image = await createImageBitmap(
      await (await fetch("data:image/png;base64," + data)).blob(),
    );
    const canvas = document.createElement("canvas");
    canvas.width = image.width;
    canvas.height = image.height;
    canvas.getContext("2d").drawImage(image, 0, 0);
    return canvas.toDataURL("image/webp", 0.9).split(",")[1];
  }, png.toString("base64"));
  writeFileSync(
    resolve(root, "public/cover.webp"),
    Buffer.from(webp, "base64"),
  );
} finally {
  await browser.close();
  await server.close();
}
