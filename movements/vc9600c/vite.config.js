import { defineConfig } from "vite";

// index.html is the running watch, parts.html the layer and disassembly viewer.
export default defineConfig({
  build: { rolldownOptions: { input: ["index.html", "parts.html"] } },
});
