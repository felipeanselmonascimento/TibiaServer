# Elysera — client web nativo (TypeScript + Vite + PixiJS + React)

Client de Tibia escrito PARA o browser (nao e' o port WASM do OTClient, que vive em
`client/` e roda hoje em play.elysera.online). Fala com o MESMO backend: login-server
(HTTP), gauth (Google), assets convertidos e o WebSocket do Canary.

## Rodar

```
python ../tools/webclient/build_assets.py   # 1x: appearances.dat + folhas -> public/webassets/ (gitignored)
npm install
npm run dev        # http://localhost:5173 (backend via serve_web.py na 8096: /login, /gauth, /game)
npm test           # vitest (inclui replay de bytes reais do servidor em tests/fixtures/)
npm run build      # tsc --noEmit + vite build -> dist/
```

Sonda headless (login -> personagem -> jogo -> anda, com screenshot):
`bash tools/webclient/probe_m1.sh 40 "Knight 2"` (saida em `$PROBE_OUT`, padrao
`$TEMP/elysera-webclient-probe`); `probe_capture.sh` grava os payloads reais para fixture.
A base e' `tools/web/headless_probe.mjs` com `PROBE_EVALS` (JS agendado por segundo) e `PROBE_KEYS`. Em dev a sessao fica em `window.__game`
(`traceOpcodes = true` loga cada opcode; `recordPayloads = true` guarda os payloads
decifrados para virar fixture).

## Estado (M1 e M2 feitos em 2026-09-07)

M2 (em cima do M1): inventario e containers (0x6E..0x72, 0x78/0x79) com painel lateral,
icones recortados das folhas por CSS e arrastar-e-soltar (inventario <-> container <->
mapa); menu de contexto (olhar/usar/abrir/girar/atacar/seguir); ataque/seguir com
quadrado de alvo e 0xA3; modos de luta (chase/safe); chat com abas (Default, Server Log,
canais via 0xAB/0xAC, privados), textos animados e misseis; prewalk classico (anima o
passo antes do 0x6D, desfaz no 0xB5); click-to-walk com A* nos tiles conhecidos (0x64);
montaria desenhada (pose z=1). Sonda: `bash tools/webclient/probe_m2.sh`.


- login HTTP -> lista de personagens -> WebSocket -> challenge 0x1F -> login RSA (0x0A,
  bloco de 128 bytes, chave do Elysera) -> XTEA + pacotes sequenciados + deflate por pacote
- parser do protocolo 15.25 (`core/protocol/GameParser.ts`, port do protocolgameparse.cpp
  com as features do `features.lua` para 1525): mapa inteiro, linhas/colunas, andares,
  criaturas/itens/efeitos, stats/skills, mensagens/falas e "so' consumo" para o resto do
  bundle de login (prey, forge, bosstiary, task board, VIP, trackers...)
- renderer Pixi: andares do mais fundo ao mais alto (perspectiva por andar), ordem do
  Tile::draw do OTClient, elevacao, padroes de item (stackable/fluido/posicao), outfits
  coloridos (mascara HSI em canvas), nomes + barra de vida, efeitos
- andar com setas/WASD/numpad (Ctrl = virar), falar com Enter; o servidor e' a autoridade
  (nada de predicao ainda)

Opcode desconhecido NAO derruba a sessao: o parser descarta o resto daquele pacote
(o framing da' o proximo ponto de sincronia) e loga `opcode nao portado ... [antes: ...]`
com hex — e' assim que a lista de parsers cresce.

**Fatia 1 (2026-09-07)**: o client se apresenta como OTClient (OS 11) e fala o wire OTCR
do Canary (0x43 features, shader em todo item, bloco wings/aura/effect/shader nos outfits
completos, shader + attached effects nas criaturas, duracao do passo no 0x6D) — o mesmo
wire do nosso OTClient; New Walking (0x45/0x47, fila de 2 passos); icones de skull/party/
emblema; barras e painel de skills; luz (canvas 1/4); minimapa; VIP; loja de NPC com o
dialogo de botoes (0x1C, conversa por TALKTYPE_PRIVATE_PN); hotkeys F1-F12 persistidas.

## Arquitetura (SOLID)

| pasta | responsabilidade | regra |
|---|---|---|
| `src/core` | contratos (interfaces) e dominio puro: protocolo binario, framing, XTEA/RSA, parser, mapa/tile/criatura, sessao | **zero** dependencia de React, Pixi, fetch ou DOM |
| `src/infra` | implementacoes dos contratos: HTTP, WebSocket, storage, inflate (fflate) | depende de `core`, nunca de `ui` |
| `src/render` | renderer do mapa (`IMapRenderer` + `pixi/`) | depende de `core`; so' desenha, "o que desenhar" vem do modelo |
| `src/state` | stores zustand (sessao de login) | estado, nao regra de negocio |
| `src/ui` | React: telas, hooks (casos de uso) e componentes | recebe servicos por injecao (`useServices()`), nunca instancia infra |
| `src/app` | composition root: `createContainer()` liga interface -> implementacao | unico lugar que conhece as classes concretas |

Inversao de dependencia na pratica: a tela de login chama `ILoginService`; quem decide
que e' `HttpLoginService` e' o `app/container.ts`. Trocar por um mock nos testes ou por
um servico de login novo nao toca a UI.

## Armadilhas que ja' custaram uma rodada

- **Byte de padding do challenge**: o `0x71` que o Canary poe no fim do 0x1F e' o proprio
  enchimento (pad=1); o FrameDecoder ja' o descarta — nao "pular 1 byte" como o OTClient.
- **`double` do Tibia nao e' IEEE**: u8 precisao + u32 (valor*10^p + INT_MAX). Speed law
  do 0x17 e as estatisticas do 0xA1 usam isso.
- **`GameMapMovePosition` esta' DESLIGADO em 1525**: 0x65..0x68 e 0xBE/0xBF NAO trazem
  posicao; a base e' a posicao central do mapa.
- **`a?.(msg.getU8())` nao le o byte quando `a` e' undefined**: ler em variavel antes.
- **Folha com branco sob alpha 0** vira quadrado branco no blend premultiplicado: as
  folhas sao premultiplicadas no `createImageBitmap` e o conversor zera o RGB transparente.
- **O BMP da folha e' bottom-up**: o OTClient inverte as linhas depois do LZMA; sem o flip
  no conversor cada sprite sai de outra celula (chao de madeira virava pedra cinza).
- **StrictMode monta/desmonta/remonta o efeito**: a conexao comeca num `setTimeout(0)`
  que o cleanup do 1o ciclo cancela.
- **OS 5** (client oficial): o Canary NAO liga o modo OTCR (item shader em todo item,
  0x43 com features, 0x6D com duracao do passo). Para auras/effects do RubinOT sera'
  preciso ir para OS 11 e portar esses extras.

## Roadmap

- M2 (pendencias): New Walking (OTCv8) em vez do prewalk classico, NPC trade, skills/
  stats em painel, VIP, hotkeys, minimapa, luz/ambiente, sons
- M3: store, helper, cyclopedia, market, wheel, forge... (os modulos Lua sao a especificacao)
