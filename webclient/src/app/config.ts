/**
 * URLs do backend. Em dev o Vite faz proxy (vite.config.ts); em producao o serve_web.py
 * atras do Caddy do play. Login, gauth e o WebSocket ficam na RAIZ da origem (sao os
 * proxies do play); so' os assets convertidos acompanham a base do build (/beta/ no live).
 */
export interface AppConfig {
  loginUrl: string;
  gauthUrl: string;
  assetsUrl: string;
  gameWsUrl: string;
}

export function loadConfig(): AppConfig {
  const origin = typeof location !== "undefined" ? location.origin : "http://127.0.0.1:5173";
  const ws = origin.replace(/^http/, "ws");
  return {
    loginUrl: import.meta.env.VITE_LOGIN_URL ?? `${origin}/login`,
    gauthUrl: import.meta.env.VITE_GAUTH_URL ?? `${origin}/gauth`,
    assetsUrl: import.meta.env.VITE_ASSETS_URL ?? `${origin}${import.meta.env.BASE_URL}webassets`,
    gameWsUrl: import.meta.env.VITE_GAME_WS_URL ?? `${ws}/game`,
  };
}
