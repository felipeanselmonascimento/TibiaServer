# Elysera — client web nativo (TypeScript + Vite + PixiJS + React)

Client de Tibia escrito PARA o browser (nao e' o port WASM do OTClient, que vive em
`client/` e roda hoje em play.elysera.online). Fala com o MESMO backend: login-server
(HTTP), gauth (Google), assets em /things/1525 e o WebSocket do Canary.

## Rodar

```
npm install
npm run dev        # http://127.0.0.1:5173 (backend via serve_web.py na 8096)
npm test           # vitest
npm run build      # tsc --noEmit + vite build -> dist/
```

## Arquitetura (SOLID)

| pasta | responsabilidade | regra |
|---|---|---|
| `src/core` | contratos (interfaces) e dominio puro: protocolo binario, XTEA, tipos de auth/jogo | **zero** dependencia de React, Pixi, fetch ou DOM |
| `src/infra` | implementacoes dos contratos: HTTP, WebSocket, storage, workers | depende de `core`, nunca de `ui` |
| `src/render` | renderer do mapa (`IMapRenderer` + `PixiMapRenderer`) | depende de `core` |
| `src/state` | stores zustand (sessao, ui) | estado, nao regra de negocio |
| `src/ui` | React: telas e componentes | recebe servicos por injecao (`useServices()`), nunca instancia infra |
| `src/app` | composition root: `createContainer()` liga interface -> implementacao | unico lugar que conhece as classes concretas |

Inversao de dependencia na pratica: a tela de login chama `ILoginService`; quem decide
que e' `HttpLoginService` e' o `app/container.ts`. Trocar por um mock nos testes ou por
um servico de login novo nao toca a UI.

## Roadmap

- M1: login -> lista de personagens -> WebSocket -> mapa renderizando -> andar
- M2: criaturas/outfits/animacoes, chat, inventario, containers, ataque
- M3: store, helper, cyclopedia, market, wheel, forge... (os modulos Lua sao a especificacao)
