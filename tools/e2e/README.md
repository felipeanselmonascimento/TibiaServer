# E2E do client

Um probe por sistema: um mod temporario em `client/mods/` loga numa conta de
teste, dirige a UI de verdade e escreve `probe_results.json` + screenshots num
`--user-dir` isolado. O `.ps1` sobe o client, espera o `done` e imprime o placar.

## Janela de Options (`run_options_probe.ps1`)

`run_options_probe.ps1` roda o teste fim a fim: abre o client logado (@test2),
varre os 6 botões da lateral + 11 sub-painéis (screenshot de cada um), reaplica
o valor de todas as ~188 opções do dataset pela mesma rota do Apply, exercita
`setTempOption` de cada widget, os 10 botões Reset (confirma e cancela),
Ok/Apply/Cancel, e prova visualmente os toggles de HUD do próprio personagem
(shots `hud_off.png`/`hud_on.png`).

```powershell
powershell -File tools\e2e\run_options_probe.ps1
```

Requer a stack docker local no ar. O mod `zz_options_probe/` é copiado para
`client/mods` só durante a execução e removido no final — ele **não pode** ficar
lá (o manifest de publish cobre `mods/`, e o probe loga sozinho numa conta de
teste).

## Falhas esperadas (não são bugs)

- `[widget] ... (SEM dataset)` para: `chatOn/chatOffCheckBox` (handler próprio
  `onChatOnCheck`), `harmonyHealth/harmonyMana` (handler `harmonyArcSide`),
  `clipSettings*Combo` (handlers do `game_cliprecorder`), scrollbars de LISTA
  (`hotkeyListScrollBar`, `conditionsListScrollBar`, `buttonListScrollBar`...)
  e widgets desabilitados de propósito (`foodBeverages`, `moveItemMusic`,
  `allowInspect`, `ambience/item/eventVolumeScrollBar`, `level/cloudsScrollBar`
  — placeholders `enabled: false`, iguais no RubinOT). O sweep chama
  `setTempOption` em TODO widget; esses nunca passam por essa rota na UI real.
- `[stub] g_client.set*EffectAlpha` — 9 sliders de alpha de efeito do painel
  Effects que dependem da camada de efeitos por categoria do engine deles
  (C++ pendente; ver relatório da sessão 2026-08-16).

Qualquer outra falha é regressão de verdade.


## Sparks da loja (`run_sparkle_probe.ps1`)

E2E da aba `Elysera Special > Sparks`: o sparkle comprado cai na purse (Store
Inbox) e **sai de la para a mochila como qualquer item**. Loga na @test2, esvazia
os sparkles que sobraram de rodadas anteriores, compra um "Special Sparkles
(green)" e arrasta da purse para a bag.

```powershell
powershell -File tools\e2e\run_sparkle_probe.ps1
$env:SPARKLE_PROBE_NOBUY = '1'   # pula a compra e move o que JA esta na purse
```

O modo `NOBUY` move o sparkle que ja esta na purse, sem gastar coin -- util para
repetir so o passo do arrasto. Sem o `movable = true` no offer o probe reproduz
exatamente o sintoma do fix de 2026-08-21: `ITEM_ATTRIBUTE_STORE` + dono no item,
o servidor so libera depot ou chao de casa propria, e a mochila responde
*"This item cannot be moved there."*

Precisa de 160+ coins na @test2, e a purse **tem** que ser esvaziada antes da
compra: se sobrar sparkle de rodada anterior (ja destravado) o teste move ele e
passa por engano.

## Lista de itens do quick loot (`run_lootfilter_probe.ps1`)

E2E das abas **skipped loot** (blacklist) e **accepted loot** (whitelist) da
janela Manage Loot Containers. Reaproveita o talkaction `!pouchtest` do probe
da pouch (instala e remove igual) e mede por COMPORTAMENTO: mata um rat de loot
deterministico (1 gold + 1 rope) e conta a rope que entrou no jogador.

```powershell
powershell -File tools\e2e\run_lootfilter_probe.ps1
#   -SkipServerRestart   talkaction ja carregada de uma rodada anterior
#   -KeepTalkAction      nao remover/reiniciar no final (para iterar)
```

Quatro fases; as duas do meio sao o **antifalso-verde** (sem elas, um quick loot
que nao recolhe nada faria as fases "nao pega" passarem de graca):

| fase | lista | rope esperada |
|---|---|---|
| A | blacklist = {rope} | nao entra |
| B | blacklist = {} | entra |
| C | whitelist = {rope} | entra |
| D | whitelist = {gold} | nao entra |

Fecha o bug de 2026-09-10: `g_game.updateLootWhiteList` (a grafia do engine
deles, chamada nos CINCO pontos do `game_quickloot` que mexem na lista) nao
existia e caia no auto-stub do `rubinot_compat` -- a lista era gravada so' no
`lootBlackWhitelist.json` do personagem, o 0x91 nunca saia, e com
`quickLootListItemIds` vazio o Canary nao filtra nada: a auto loot recolhia
TUDO. **A lista vive no servidor e persiste** (o client a reenvia a cada
`onGameStart`), entao rodada com o shim quebrado herda a lista da rodada
anterior -- foi o que apareceu na prova de regressao.

## Loot Pouch (`run_pouch_probe.ps1`)

E2E da Loot Pouch de 390 coins (item 23721) do `Elysera Special > Items`, no
modelo do RubinOT. Loga na @test2 e faz o ciclo inteiro na conta de teste:

```powershell
powershell -File tools\e2e\run_pouch_probe.ps1
#   -SkipServerRestart   talkaction ja carregada de uma rodada anterior
#   -KeepTalkAction      nao remover/reiniciar no final (para iterar)
```

O script instala `zz_pouch_e2e.lua` (talkaction `!pouchtest`, so responde a char
de conta de teste) em `server/data/scripts/talkactions/player/`, reinicia o
servidor, roda o probe e **remove tudo** no final. Requer a stack docker no ar.

### O que a Loot Pouch E' (e o que ela nao e)

**Nao e a "gold pouch" oficial.** No RubinOT ela e o **interruptor da auto loot**:
clique direito nela e o menu oferece "Enable/Disable auto loot"
(`gameinterface.lua` ~1328, codigo deles ja portado), e com isso o loot do que
voce mata cai dentro dela. Por consequencia ela guarda LOOT, nao so as tres
moedas -- e por isso a checagem `moedas/loot_entra` espera que uma rope ENTRE,
ao contrario da regra oficial do Canary.

Implementacao: `server/data/scripts/creaturescripts/others/loot_pouch.lua`
(extended opcode 116) + `client/mods/game_lootpouch/` + os shims
`Item:isLootPouch` / `Item:getLootPouchState` / `g_game.updateLootContainer` no
`rubinot_compat`. O motor da auto loot ja existia no Canary (`checkAutoLoot` +
`playerQuickLootCorpse`), so estava desligado por config.

### O que ele prova, em ordem

1. **loja** — a oferta chega com preco 390 e itemId 23721; a compra debita 390 e
   entrega na Store Inbox; a 2a compra e RECUSADA pelo servidor e nao cobra
2. **container** — a pouch abre (32 slots, paginada) e aceita moeda E loot comum
3. **quick loot** — sem marcar a pouch como container da categoria Gold o ouro
   fica na mochila; marcando (0x90 acao 0, categoria 30) ele vai para a pouch
4. **UI** — `Item:isLootPouch()` e' true e `g_game.updateLootContainer` e' bind
   de verdade (nao o auto-stub), que sao as duas condicoes do menu de contexto
5. **interruptor** — o estado chega do servidor (0/1, 255 = esconder a opcao); o
   toggle do menu grava `features/autoloot`; o `!autoloot` mexe no MESMO KV e o
   menu enxerga na hora; sem a pouch o estado volta 255
6. **auto loot de verdade** — `!pouchtest kill` cria um rat com loot fixo e o
   mata COM O JOGADOR como causador: desligada, o ouro na pouch nao muda e o
   corpo fica cheio; ligada, o ouro da pouch sobe

Fecha devolvendo o estado (pouch removida, coins repostos).

### A moldura verde/vermelha

Ligada, a bolsa ganha um contorno **verde**; desligada, **vermelho**. E' arte deles
(`/images/game/items/loot-pouch-enabled|disabled.png`, 32x32, contorno de 1 px),
achada no binario: o engine deles compara o estado com 0xFF e monta o caminho
`/data/images/game/items/loot-pouch-%s` com "enabled"/"disabled". Desenho no
`UIItem::drawSelf` (C++), alimentado por `g_game.setLootPouch` -- assim vale em
QUALQUER tela que mostre o item e muda junto com o toggle. A checagem
`autoloot/moldura` prova que o mod segue alimentando o C++.

A moldura **nao** aparece na loja: os UIItem da vitrine sao `virtual: true`, e ali
o contorno nao diria nada (a oferta nao esta ligada nem desligada). E' estado da
bolsa que voce TEM.

O menu de contexto usa markup inline deles
(`[img src='/images/store/icon-yes.png' ...] Enable auto loot`); sem tratar, a tag
saia CRUA na opcao. O `setRichText` do rubinot_compat agora vira icone do widget.
Duas checagens: `ui/menu_img_markup` prova o parse e `autoloot/opcao_no_menu` ABRE
o menu de verdade e fotografa (`shots/menu_contexto.png`).

Para abrir o menu no teste, dois detalhes que custaram rodada:

- a assinatura e `createThingMenu(tile, posicaoDoMenu, lookThing, useThing,
  localPlayer)` -- o 1o e um TILE (linha ~1215 chama `tile:getTopWrapableThing()`),
  aceita nil; passar widget ali estoura a funcao e o menu nunca nasce
- o `UIPopupMenu:display` DESISTE em silencio se o mouse estiver grabbed ou o menu
  ficar sem opcao, entao a janela de Quick Loot aberta da fase anterior tem que ser
  fechada antes

### So a Loot Pouch colhe de longe

Regra: **longe do corpo entra so o que e roteado para a Loot Pouch**; qualquer
outro container exige estar do lado, a mesma condicao que o quick loot manual ja
usa (`areInRange<1,1,0>`, mesmo andar). E o que faz a bolsa de 390 coins valer
alguma coisa para paladino e mago -- eles matam longe.

Mora no `playerQuickLootCorpse`, ITEM A ITEM (`game.cpp`): para cada peca compara
o container resolvido da categoria com `player->getLootPouch()`.

**Nao se usa o `isReachable` do `Creature::onDeath` para isso, e ele foi
removido.** Ele chamava `getPathMatching(startPos, ...)`, sobrecarga que repassa
`creature = nullptr`; nesse modo o A* pega o tile por `getTileWithFloorCursor` e
**pula o filtro de caminhabilidade** (`getPathfindingTile`, `map.cpp` ~1096) --
atravessa parede e da sempre true. Medido: corpo murado por 8 tiles BLOCKSOLID e
mesmo assim recolhido. Ou seja o gate nunca gateou, so gastava um A* por morte.

Duas checagens, com `!pouchtest killfar` (mata o rat, leva o corpo para 5 SQMs e
**mura os 8 vizinhos** com item bloqueante):
`autoloot/pouch_colhe_longe` (o ouro, roteado para a pouch, entra) e
`autoloot/bag_comum_exige_perto` (a rope, de container comum, NAO entra).

Tres armadilhas de quem for medir alcance por aqui, todas custaram rodada:

- `creature:getPathTo` (Lua) e **por criatura** e recusa tile OCUPADO: media o rat
  vivo em cima do tile, nao a mureta. Deu "sem caminho" tres vezes seguidas sem
  que nada estivesse bloqueando, e quase fez o teste passar medindo o caminho
  antigo.
- `Game.createMonster` com `force=true` **realoca** o bicho para um tile valido --
  o corpo nem nascia onde o teste pediu.
- o item 1025 e "earth", nao parede. Conferir com `ItemType(id):isBlocking()` e
  `Tile:hasProperty(CONST_PROP_BLOCKSOLID)` antes de confiar numa mureta.

E uma do harness: o dump de estado do `!pouchtest` tem limite pratico de tamanho
-- acrescentar campo grande (o conteudo do corpo) fez o servidor parar de
responder ao `state`, sem erro no log. Campo curto (contagem) resolve.

### Os 4 botoes da janela Manage Loot Containers

Sao dois pares (coluna **Loot** e coluna **Obtain**), cada um com *selecionar* e
*limpar*. **Tres dos quatro estavam quebrados**, cada um por um motivo diferente --
e nenhum deles dava erro visivel:

1. **`setInputLockWidget(nil)` roubava o grab.** O `startChooseItem` pega o mouse e
   duas linhas depois chama `hideQuickLoot()`, que faz `g_client.setInputLockWidget(nil)`;
   o nosso `UIManager::setInputLockWidget` resetava os receivers SEMPRE, desfazendo o
   grab recem-feito. O clique seguinte no container nunca chegava ao modulo. Corrigido
   para so' resetar quando o receiver ainda era o widget travado.
2. **O sinal tem nome e formato diferentes.** O C++ emite
   `onQuickLootContainers(fallback, lista)` com triplas
   `{categoria, containerLoot, containerObtain}`; o modulo escuta
   `onParseLootContainers(fallback, loot, obtain)` com DOIS MAPAS. O handler nunca
   disparava: a janela ficava CEGA -- voce marcava o container, o servidor aceitava e
   mandava a atualizacao, e a tela nao mostrava nada. Ponte no `rubinot_compat`.
3. **`g_game.removeObtainContainer` nao existia** -- caia no auto-stub, e o X da
   coluna Obtain nao mandava pacote nenhum. Shim: acao 5 do 0x90.

E um quarto, so cosmetico: **`refreshList` era chamado e nunca definido**
(`addEvent(refreshList, 500)` virava `addEvent(nil)`), entao a lista nao se
redesenhava depois de limpar.

Cobertura: `botoes/limpar_loot`, `botoes/selecionar_arma_o_grab`,
`botoes/selecionar_loot` e `botoes/limpar_obtain`. O teste clica no botao DE VERDADE
e depois entrega ao handler a posicao do widget da pouch -- que e' o que o mouse faz.

### Clicar no corpo faz QUICK LOOT (nao abre)

E o que o Felipe viu no RubinOT: clicar no corpo nao abre o container, tenta
recolher -- e se nada estiver configurado no loot manager vem a mensagem
"You looted none of the dropped gold and none of the items."

A logica ja estava portada (`game_interface` ~1446) com a opcao **`lootControl`**
(1 = botao direito, que e o padrao; 2 = SHIFT+direito; 3 = botao esquerdo), mas
ficava MORTA: `Item:isCorpse()` era stub `false` no rubinot_compat, com um
comentario dizendo "portar a flag em C++ fica para depois".

As flags existiam o tempo todo no appearances (`corpse = 42`, `player_corpse = 43`)
e o nosso parser as pulava -- estavam literalmente comentadas em `thingtype.cpp`
("// corpse / // player_corpse"). Agora sao lidas, viram
`ThingFlagAttrCorpse/PlayerCorpse` e sao bind em Thing e ThingType. O `inCorpse`
(item DENTRO de um corpo aberto) nao tem flag: sai do container pai, em Lua.

`ui/flag_corpse` cobre isso -- num corpo DE VERDADE (o rat recem-morto), nao na
bag do `!pouchtest corpse`, que e id 1987 e nao e corpo nenhum.

### Capacidade: 32 e' PAGINA, nao teto

A janela mostra 32 slots e "Page 1 of 1", o que faz a pouch parecer uma bag comum.
Nao e: o `size() >= capacity()` do `container.cpp` (~590) e' pulado quando
`hasPagination()`, e a pouch tem paginacao ligada. O teto real e o
`lootPouchMaxLimit` (2000 itens, contando o que estiver dentro de sub-containers).
O `capacidade/passa_de_32` prova enchendo alem disso -- mediu **42 itens** com
`getCapacity()` respondendo 32.

Para medir e' preciso levantar a **capacidade de peso do personagem** antes: item
dentro da pouch continua pesando, e sem isso o enchimento parava em 16 ropes e
parecia limite de container. O comando desfaz o enchimento depois de medir --
senao o peso sobra e as fases de quick loot / auto loot nao recolhem mais nada.

### Comandos do `!pouchtest`

`reset [coins]`, `state`, `seed`, `corpse`, `clean`, `autoloot [0|1|2]`, `fill [n]`,
`kill` e `killfar` (diagnostico manual de alcance -- ver a secao acima).
O `kill` usa `MonsterType("Rat"):addLoot()` (o `Monster:setLoot` nao existe) e
mata com `combat:execute(player, ...)` -- `monster:remove()` nao larga loot e
`addHealth(-n)` sem atacante deixa o corpo sem dono, e nos dois casos o
`Creature::onDeath` nem chega no `checkAutoLoot`.

### Armadilhas que este probe custou

- **Talkaction com parametro precisa de `separator(" ")`**: o default do Canary
  e `"` e `TalkActions::checkWord` rejeita qualquer param diferente dele — os
  comandos sumiam em silencio, sem erro no log.
- **A porta 7172 nao serve de sonda de boot**: o docker-proxy aceita a conexao
  com o Canary ainda carregando. O sinal honesto e `server online!` no
  `docker logs`.
- **Coins tem dois pools**: oferta com `coinType` Transferable gasta
  `removeTransferableAndTibiaCoins`, que tira dos transferable primeiro —
  medir so `getTibiaCoins()` da a impressao de que a compra saiu de graca.
- **A Store Inbox fecha sozinha** quando a entrega da compra reordena os slots
  (o open com stackpos velho volta `Sorry, not possible`); o probe reabre pela
  bolsa a cada tentativa.
- **Id de container do client x do servidor**: o `0x90` viaja com o container em
  `pos.y & 0x0F` e o servidor resolve contra a PROPRIA tabela de containers
  abertos. Depois de fechar tudo e reabrir, o backpack e a inbox correm pelo id
  0 -- quando os dois lados numeram diferente, marcar o container de loot vai
  para o container errado e **o servidor nao reclama**: o unico sintoma e o ouro
  continuar caindo na mochila. O probe reabre a inbox do zero e re-tenta.
- **Push de extended opcode no meio da compra corrompe a Store Inbox**: mandar o
  estado da pouch de dentro do `processItemPurchase` enfia o pacote entre o
  BatchUpdate e a entrega, e o clique seguinte na pouch volta `Sorry, not
  possible`. Vai por `addEvent` no tick seguinte.
- **MoveEvent de equip nesta bolsa quebra o abrir**: item com moveevent de equip
  vira equipamento aos olhos do `playerUseItem` e o clique deixa de abrir o
  container. Foi tentado (para empurrar o estado quando a pouch entra/sai) e
  removido -- quem avisa e o login, o proprio toggle e a compra.

## Animacoes de auto-attack melee (`run_atkanim_probe.ps1`)

Valida o port do oficial 15.12 ("Show Melee Attack Animation"): amostragem da
tabela gerada (`gen_attack_anim_data.py`, campo 64 do appearances), depois
loga o Knight 2 (@test2, runner poe god), invoca Trolls na praca das Linked
Tasks e confere pelo contador C++ (`g_client.getMeleeAttackAnimationCount`)
que o servidor manda um efeito 304..309 por golpe, que o id casa com a arma
empunhada e que o toggle funciona pelo bind e pela opcao `meleeAttacks` do
client_settings. Screenshot do golpe como prova visual de melhor esforco.

```powershell
powershell -File tools\e2e\run_atkanim_probe.ps1
```
