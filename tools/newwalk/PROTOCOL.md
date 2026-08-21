# New Walking (OTCv8 predictive walk) — port para Elysera

Objetivo: acabar com a engasgada na troca de direção. O engasgo é 100% gating client-side
do protocolo clássico (prewalk de 1 passo + espera de confirmação do servidor por passo).
O RubinOT usa o **new walking** do OTCv8: o client anda por previsão com fila de N passos e
`walkId`, o servidor reconcilia por `walkId`.

Fontes:
- Formato do pacote 0x45 confirmado no binário do RubinOT (`rubinot_dx.exe`, engine OTCv8),
  funções `Game::walk`=0x140861fc0, `sendNewWalk`=0x140759a00, `preWalk`=0x140887c60,
  `canWalk`=0x140887150, `cancelNextWalk`=0x140875940.
- Lado servidor: `OTCv8/forgottenserver` (clone em scratchpad `fs_ref/`) —
  `protocolgame.cpp` parseNewWalking/sendWalkId/sendNewCancelWalk/sendPredictiveCancel,
  `game.cpp` playerNewWalk, `walkmatrix.h`.

Feature id: **GameNewWalking = 90** (bate com nosso `client/modules/gamelib/const.lua:259`).

## Wire protocol

### Client → Server: 0x45 (sendNewWalk)
```
u8   0x45
u32  walkId            // contador do client, ++ a cada novo walk enviado
i32  predictiveWalkId  // walkMatrix.get(destino) do client; pode ir 0 (matriz vestigial)
u16  x, u16 y, u8 z    // posição do player ANTES de mover, JÁ incluindo o prewalk
u8   flags             // 0x01 = prewalk, 0x02/0x04 = autowalk (ver nota)
u16  numdirs           // 1..4096
u8[] dirs              // 1=E 2=NE 3=N 4=NW 5=W 6=SW 7=S 8=SE
```
Nota flags: parseNewWalking lê `preWalk = flags & 0x01`; playerNewWalk lê `autoWalk = flags & 0x04`.
O binário do RubinOT manda a flag de prewalk. Manter 0x01 p/ prewalk manual e 0x04 p/ autowalk.

### Server → Client: 0x45 (sendNewCancelWalk)
```
u8  0x45
u8  direction   // player->getDirection(); client cancela o walk e vira p/ essa direção
```
Depois o servidor faz `walkId += 1; sendWalkId();`

### Server → Client: 0x46 (sendPredictiveCancel)
```
u8  0x46
u16 x, u16 y, u8 z
u8  direction
```
Client marca a matriz (tile virou não-andável) p/ não reprever ali. Vestigial no fork de ref
(updatePosition nunca chamado) — implementar de verdade chamando updatePosition no move do player.

### Server → Client: 0x47 (sendWalkId)
```
u8  0x47
u32 walkId   // walkId autoritativo do servidor
```
Client: descarta previsões com walkId antigo; reconcilia o contador.

## Lógica servidor (parseNewWalking)
```
playerWalkId = u32; predictiveWalkId = i32; pos = getPosition; flags = u8;
numdirs = u16 (1..4096); dirs[] (map 1..8)
addTask:
  destination = getNextPosition(dirs.front, pos)
  if (preWalk && predictiveWalkId < walkMatrix.get(destination)) { walkId++; sendWalkId(); return }
  if (playerWalkId < walkId) return           // walk obsoleto (mandado antes do cancel chegar)
  g_game.playerNewWalk(playerId, pos, flags, dirs)
```
`playerNewWalk` (game): valida `pos` contra a fila de walk do servidor (limit 3 passos à frente);
se manual e desync (`limit==0 || nextpos != pos`) → `sendNewCancelWalk()`; senão faz
`startAutoWalk(dirs)` (append). Autowalk tem fallback de re-pathing.

`checkPredictiveWalking(pos)`: chamado quando um tile muda (move de criatura, add/remove item);
se o tile ficou não-andável e está no range da matriz → `walkMatrix.update(pos)` + `sendPredictiveCancel`.

Membros novos no ProtocolGame: `uint32_t walkId = 0; WalkMatrix walkMatrix;`
Features: setar `GameNewWalking` no handshake OTCR (nosso client manda otclientV8 no login).

## Lógica cliente
Já temos a máquina de reconciliação: `LocalPlayer::m_preWalks` (deque) + pop no confirm do
servidor (`LocalPlayer::walk` localplayer.cpp:69). Falta:
- `Game::m_walkId` (u32) + `Game::walk`: quando feature on, `sendNewWalk` em vez de 0x65-68.
- `ProtocolGame::sendNewWalk(walkId, predictiveWalkId, pos, flags, dirs)`.
- Parse de 0x45/0x46/0x47 entrando (parseNewWalkCancel / parsePredictiveCancel / parseWalkId).
- Client WalkMatrix (idêntica à do server) p/ computar predictiveWalkId e aplicar 0x46.
- `LocalPlayer`: permitir N prewalks (`m_walkMaxSteps` > 1), corrigir gating do walking.lua e
  as pontes reais em rubinot_compat (getPreWalkLockedDelay, finishServerWalking, cancelNextWalk,
  setWalkProtection, getPrewalkingPosition).
- `cancelNextWalk` (client→server 0x76 + u8) — usado pelo "dash".

## walkId = GERAÇÃO (não contador por-passo)
O client manda SEMPRE a geração atual (m_walkId) em todo 0x45; NÃO incrementa por passo.
O servidor incrementa a SUA geração só ao rejeitar um walk (sendNewCancelWalk) e devolve via
0x47; o client adota (m_walkId = serverWalkId). Walks em voo com geração antiga chegam ao
servidor com playerWalkId < walkId e são descartados. Ambos começam em 0.

## Status (implementado)
- M1 (client) FEITO e compila: walkmatrix.h, protocolcodes (ClientNewWalk=69,
  GameServerNewCancelWalk/PredictiveWalkCancel/WalkId=69/70/71), game.h/.cpp (m_walkId,
  m_walkMatrix, Game::walk(dir,preWalked), newWalk, process*), sendNewWalk, parse 0x45/0x46/0x47,
  feature GameNewWalking=137 (C++ const.h + Lua const/compat + features.lua v>=1525 +
  setWalkMaxSteps(2)), stubs g_game.setWalkProtection/cancelNextWalk no rubinot_compat.
- M2 (server) FEITO, buildando: walkmatrix.hpp, parseNewWalking (case 0x45), sendWalkId (0x47),
  sendNewCancelWalk (0x45), sendPredictiveCancel (0x46), checkPredictiveWalking, membros
  walkId/walkMatrix, Game::playerNewWalk (só walk manual; autowalk fica no 0x64),
  Creature::getWalkDirectionList/queueWalkDirection (append no front; fila consumida do back),
  Player::sendNewCancelWalk. Gate em isOTCR (=true p/ nosso client: os OTC + otclientV8==0).
  Matriz preditiva (0x46) fica DORMENTE (updatePosition não é chamado — igual ao fork de ref;
  get() sempre 0, sem bug). O que dá a suavidade é o walkId reconcile + o canWalk.
- M3 (client) FEITO: canWalk sob New Walking libera o próximo passo pelo timer da ANIMAÇÃO
  (m_walkTimer >= getStepDuration) em vez da confirmação do servidor; m_walkMaxSteps=2.
- M4 E2E local FEITO (2026-08-20, tools/e2e/run_walk_probe.ps1): 11/0 checks. feature on,
  walkMaxSteps=2, player anda 9x, deslocamento 9 tiles, onCancelWalk=2 (paredes do templo,
  não desync), sem erro/crash no server. Movimento com New Walking ligado = prova de que o
  server processou o 0x45 (com feature on o client manda SÓ 0x45, não 0x65 — sem case no
  server o player não andaria nada).

## Falta para o LIVE (mesmo corte, protocolo novo dos dois lados)
1. Build server image (workflow "Build server image" -> GHCR) ANTES do Deploy server.
2. publish_client.ps1 (client cifrado + manifest) no MESMO corte.
Se um lado subir sem o outro: client novo (só 0x45) contra server velho = não anda; server
novo é retrocompatível (mantém 0x65-0x68), então um client velho segue andando no clássico.
Ainda NÃO commitado.

## Armadilha achada em jogo (2026-08-20): soltar a tecla matava o passo predito

Sintoma do Felipe: "mudando de direção rapidamente ele para um instante e continua", em
qualquer char, local E live. Reproduzido com injeção de teclado real (PostMessage de
WM_KEYDOWN/UP com timing humano: taps de 90-280ms + gaps aleatórios — taps perfeitos de
robô NÃO reproduzem). Ciclo do bug, medido com o hook `_WDBG` do walking.lua:

1. tap curto envia o 0x45 predito e a tecla é solta ANTES da animação acabar;
2. no fim do passo o `onWalkFinish` chama `walk(nextWalkDir)` com a tecla já solta →
   caía no ramo "mesma direção sem tecla" → `g_game.stop()` (0x69);
3. o servidor recebe o stop com o passo em voo → `playerStopAutoWalk` → cancel;
4. o client leva o cancel → `cancelWalk()` → `lockWalk()` de **250ms**;
5. os taps seguintes caem em `isWalkLocked()` e são ENGOLIDOS → "para um instante".

Na sessão de teste: 16 stops → 6 cancels → 20+ taps engolidos em 15s de dancinha N/S.

**Fix (só Lua, client/modules/game_walking/walking.lua):** sob `GameNewWalking`, o ramo
de tecla-solta só manda `g_game.stop()` se há `isAutoWalking()` ou `isServerWalking()`
de verdade a parar — walk manual predito termina sozinho no servidor. Depois do fix, a
mesma sequência: 0 stops, 0 cancels, 0 taps engolidos; E2E 11/0 com onCancelWalk=0.

**Segunda armadilha (GOD/WASD, mesma sessão): diagonal re-enviava o mesmo 0x45.**
Diagonais NUNCA fazem prewalk (walking.lua exclui dirs 4-7), então o passo é
server-paced: o client manda o 0x45 e fica parado esperando o servidor mover. Só que o
keyPress repete (~30ms) e o walking.lua re-enviava o MESMO passo da MESMA posição —
`playerNewWalk` valida a pos contra a fila e trata como desync → sendNewCancelWalk.
Com GOD (passo ~50ms) na diagonal: cancel a CADA passo (31 em 30s), boneco virando de
lado (o cancel seta direction), lockWalk comendo 5 passos por vez, e a sensação de
"pula 2 sqm" (para no cancel + server move de 60ms logo atrás). Fix (walking.lua):
`pendingServerWalk` — depois de `g_game.walk(dir, false)` (sem prewalk) os repeats só
enfileiram `nextWalkDir` até o servidor mover/cancelar (limpo em onWalk/onCancelWalk,
timeout 1s). Depois: 0 cancels, diagonal server-paced regular (~335ms/passo no GOD).

Debug futuro: `walk()` chama `_WDBG(tag, dir, ticks)` (global, no-op quando ausente) em
cada early-return — um mod pode setar `rawset(_G, "_WDBG", fn)` e ver por que um passo
não saiu. Atenção: escrever em `modules.game_walking.<fn>` NÃO substitui a função vista
por dentro do módulo (o proxy `modules` não escreve no env) — para simular tecla em
teste, o patch tem que ser em `g_keyboard.isKeyPressed`. Simular WASD exige Chat Off de
verdade: `modules.game_console.toggleChat()` (disableChat sozinho não basta).

## +25ms por passo manual: NÃO é do New Walking (corrigido 2026-08-21)

O port original somava +25ms em todo passo manual do local player sob GameNewWalking
("buffer anti-jitter"). Conferido no fonte do OTCv8 (otcv8-dev, creature.cpp:931): o +25
é a feature SEPARADA `GameSlowerManualWalking` (id 91) — e o `sendFeatures()` do
OTCv8/forgottenserver de referência liga GameNewWalking mas **não** liga essa. Efeito do
+25 indevido: todo passo de seta ~17% mais lento que o fork (lvl 500: 174ms vs 149ms/tile;
medido com tools/e2e/run_mount_probe.ps1). Fix: feature C++ própria
`GameSlowerManualWalking = 138` (const.h), o `duration += 25` gateado nela e ninguém a
liga — comportamento idêntico ao fork. A matemática de velocidade em si é IGUAL nos dois
pares (fork: interno `220+2*(lvl-1)`, manda `/2` ao client e usa `log(speed/2+B)`;
Canary: interno `110+(lvl-1)` direto e `log(speed+B)` — mesma curva; lvl 500 = 609
"displayed" = ~149ms/tile em chão 150 nos dois). Mount: +10 no mounts.xml do Canary é
escala displayed (o +10 do TFS vale metade) — montado ~1,5ms/tile mais rápido, nunca
mais lento (probe: 148 vs 148 autoWalk, 174 vs 176 manual pré-fix).

## Riscos
- Anti-cheat/validação de movimento do Canary pode rejeitar passos preditos → sendNewCancelWalk
  em loop. Testar exaustivo antes do live.
- Precisa rebuild da imagem do server (GHCR) E publish do client no mesmo corte (protocolo novo).
- authType=session já roda; não interfere.
