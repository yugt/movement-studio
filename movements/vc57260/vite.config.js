import { defineConfig } from "vite";

// index.html is the running watch, parts.html the static Elm viewer.
export default defineConfig({
  build: { rolldownOptions: { input: ["index.html", "parts.html"] } },
});
