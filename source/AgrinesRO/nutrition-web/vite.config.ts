import {defineConfig} from "vite";

export default defineConfig({
  base: "/nutrition/",
  server: {
    proxy: {
      "/api/v1": "http://127.0.0.1:8765",
      "/v1": "http://127.0.0.1:8765"
    }
  },
  build: {outDir: "../science-tools/nutrition-web-dist", emptyOutDir: true}
});
