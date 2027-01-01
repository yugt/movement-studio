// Writes public/cover.webp from the built page: npm run cover -w pp6300, after
// `npm run build -w pp6300`.
import { writeFile } from "node:fs/promises";
import { chromium } from "playwright";
import { preview } from "vite";

const size = 920;
const root = new URL("..", import.meta.url).pathname;
const server = await preview({
  configFile: false,
  root,
  build: { outDir: "dist/site" },
  preview: { host: "127.0.0.1", port: 0 },
});
const browser = await chromium.launch();
try {
  const page = await browser.newPage({
    viewport: { width: size, height: size },
  });
  await page.goto(
    server.resolvedUrls.local[0] + "?at=2026-03-14T10:08:42&play=0",
  );
  await page.waitForSelector(".loader", { state: "detached" });
  await page.getByRole("button", { name: "Focus view", exact: true }).click();
  await page.getByRole("button", { name: "Zoom in", exact: true }).click();
  await page.addStyleTag({
    content:
      "body * { visibility: hidden } watch-stage, watch-stage * { visibility: visible }",
  });
  await page.waitForTimeout(5000);
  const png = (await page.screenshot()).toString("base64");
  const webp = await page.evaluate(async (data) => {
    const image = new Image();
    image.src = "data:image/png;base64," + data;
    await image.decode();
    const canvas = document.createElement("canvas");
    canvas.width = image.width;
    canvas.height = image.height;
    canvas.getContext("2d").drawImage(image, 0, 0);
    return canvas.toDataURL("image/webp", 0.9).split(",")[1];
  }, png);
  await writeFile(root + "public/cover.webp", Buffer.from(webp, "base64"));
} finally {
  await browser.close();
  await server.close();
}
