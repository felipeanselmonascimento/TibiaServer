# Ponte com o editor de mapas (`tools/rme/`)

Deixa o Claude Code ler e editar o mapa **de dentro** do canary map editor
(fork do Remere's, em `Desktop/RemeresMapEditor/canary-map-editor-v4.0-windows`),
usando os brushes e o `borderize` do próprio editor em vez de reimplementar OTBM.

Duas metades:

- `claude_bridge.lua` — roda dentro do editor, em loop, lendo comandos de um JSON
- `mcp_server.py` — servidor MCP (stdio, sem dependência) que expõe isso como ferramentas
- `bridge.py` — o cliente que os dois usam; serve também como CLI de depuração

## Usar

```powershell
python tools/rme/install.py     # copia o .lua para a pasta scripts/ do editor
```

No editor: abre o mapa → **Scripts → Claude Bridge → Run** (ou duplo-clique na
lista). O MCP já está registrado em `.mcp.json` na raiz do repo.

Depuração sem MCP:

```powershell
python tools/rme/bridge.py ping
python tools/rme/bridge.py apply_brush '{"brush":"grass","x":1000,"y":1000,"z":7,"w":8,"h":8}'
```

## Ferramentas

`rme_ping`, `rme_map_info`, `rme_read_region`, `rme_brushes`, `rme_apply_brush`,
`rme_borderize`, `rme_add_item`, `rme_camera`, `rme_logs`, `rme_eval`, `rme_stop`.

Toda escrita entra em `app.transaction`, então **Ctrl+Z desfaz**. Quem salva o
mapa é o humano — a ponte nunca grava em disco.

## Armadilhas do editor (todas custaram tempo)

- **`SCRIPT_DIR` nunca é atribuído** no fonte do editor — só lido, em
  `lua_api_app.cpp:424`. Então `app.storage` cai no fallback `"."` e os JSON vão
  parar no **diretório de trabalho do processo**, não em `scripts/`. Por isso o
  `bridge.py` sonda os candidatos em vez de fixar caminho.
- **`tile:applyBrush` recebe o _nome_ do brush** (`std::string`), não o objeto que
  `Brushes.get()` devolve — ver `applyBrushToTile` em `lua_api_tile.cpp:277`.
  Passar o objeto falha em silêncio: pinta zero e não levanta erro.
- **`Brushes.getNames()` não é exaustivo.** `sand` resolve em `Brushes.get()` sem
  aparecer na listagem. O `rme_brushes` devolve `exists` justamente por isso.
- **O painel de Scripts só mostra os `print` quando o script termina** — e a ponte
  não termina. Por isso existe o `rme_logs`.
- **HTTP não serve de canal:** `isUrlSafe` em `lua_api_http.cpp` bloqueia
  localhost/127.\*/0.0.0.0/[::1] de propósito, e `sol::lib::io` não é aberto
  (`lua_engine.cpp`), então não há `io.open`. Sobra `app.storage`.
- No `borderize`, usar `getTile` e **não** `getOrCreateTile` no anel em volta da
  área — senão cada pintura cria uma coroa de tiles vazios no mapa.

## Limites

- 4096 tiles por comando, para não travar a UI do editor
- a ponte para sozinha depois de 20 min sem comando
- enquanto roda, ela faz `sleep(100ms)` + `yield` em loop; o editor fica um pouco
  mais lento
- `rme_eval` executa Lua arbitrário dentro do editor. É canal local, sem rede —
  mas é a razão de `ops` ser global no `.lua`: dá para redefinir comando em
  runtime sem reabrir o script.
