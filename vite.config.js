import { spawn } from "node:child_process";
import { cpSync } from "node:fs";
import { resolve } from "node:path";
import { createServer, defineConfig } from "vite";
import { lazySites } from "./scripts/sites.mjs";
import { movements } from "./scripts/movements.mjs";

const selected = process.env.GALLERY_SLUGS?.split(" ");
const apps = movements().filter(
  ({ slug }) => !selected || selected.includes(slug),
);
const html = (value) =>
  value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;");

function card({ slug, title, summary, cover }) {
  return `<a class="movement" href="./${slug}/" draggable="false">
    <div class="display">${cover ? `<img src="./${slug}/cover.webp" alt="" draggable="false" width="920" height="920">` : "<span>CAD</span>"}</div>
    <h2>${html(title)} <span aria-hidden="true">↗</span></h2>
    <p>${html(summary)}</p>
  </a>`;
}

function prepare(slug) {
  return new Promise((resolve, reject) => {
    const child = spawn("npm", ["run", "elm", "--if-present", "-w", slug], {
      stdio: "inherit",
    });
    child.on("error", reject);
    child.on("exit", (code) =>
      code === 0 ? resolve() : reject(Error("Cannot build " + slug)),
    );
  });
}

function directoryUrls(server) {
  server.middlewares.use((req, res, next) => {
    const url = new URL(req.url, "http://localhost");
    if (!apps.some((app) => url.pathname === "/" + app.slug)) return next();
    res.writeHead(308, { Location: url.pathname + "/" + url.search });
    res.end();
  });
}

export default defineConfig({
  base: "./",
  appType: "mpa",
  publicDir: false,
  optimizeDeps: { entries: ["index.html"] },
  server: { watch: { ignored: ["**/movements/**", "**/templates/**"] } },
  plugins: [
    {
      name: "movement-collection",
      transformIndexHtml(source) {
        if (selected && !selected.includes("st-36")) {
          source = source
            .replace("./st-36/share.jpg", `./${apps[0].slug}/cover.webp`)
            .replace("image/jpeg", "image/webp")
            .replace('content="1200"', 'content="920"')
            .replace('content="630"', 'content="920"');
        }
        return source.replace("<!-- movements -->", () =>
          apps.map(card).join("\n"),
        );
      },
      configureServer(server) {
        directoryUrls(server);
        const sites = lazySites(apps, prepare, (app, base) =>
          createServer({
            root: app.dir,
            configFile: false,
            base,
            appType: "mpa",
            cacheDir: resolve(app.dir, "node_modules/.vite"),
            // Discover worker dependencies before the first CAD visit triggers a reload.
            optimizeDeps: { entries: ["index.html", "src/*-worker.js"] },
            server: { middlewareMode: true, ws: { server: server.httpServer } },
          }),
        );
        server.middlewares.use(sites.handle);
        server.httpServer.once("close", () =>
          sites
            .close()
            .catch((error) => server.config.logger.error(error.message)),
        );
      },
      configurePreviewServer: directoryUrls,
      writeBundle({ dir }) {
        for (const app of apps)
          cpSync(resolve(app.dir, "dist/site"), resolve(dir, app.slug), {
            recursive: true,
          });
      },
    },
  ],
});
