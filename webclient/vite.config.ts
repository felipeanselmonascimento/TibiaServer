import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";
import { fileURLToPath, URL } from "node:url";

// Em dev, tudo que e' backend passa pelo serve_web.py (porta 8096), que ja' faz
// os proxies para login-server (/login), gauth (/gauth), assets (/things) e o
// WebSocket do jogo (/game). Em producao o Caddy do play faz o mesmo papel.
const backend = process.env.ELYSERA_BACKEND ?? "http://127.0.0.1:8096";

export default defineConfig({
  // WEBCLIENT_BASE=/beta/ : build para morar num subcaminho do play (tools/web/serve_web.py --mount)
  base: process.env.WEBCLIENT_BASE ?? "/",
  plugins: [react()],
  resolve: { alias: { "@": fileURLToPath(new URL("./src", import.meta.url)) } },
  server: {
    port: 5173,
    proxy: {
      "/login": backend,
      "/gauth": backend,
      "/things": backend,
      "/game": { target: backend, ws: true },
    },
  },
  test: {
    environment: "jsdom",
    include: ["tests/**/*.test.ts", "tests/**/*.test.tsx"],
  },
});
