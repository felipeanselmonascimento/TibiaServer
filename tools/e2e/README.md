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


## Loot Pouch da loja (`run_pouch_probe.ps1`)

E2E da mochila de 390 coins (gold pouch, item 23721) do `Elysera Special > Items`.
Loga na @test2 e faz o ciclo inteiro na conta de teste:

```powershell
powershell -File tools\e2e
powershell -File tools\e2e\run_pouch_probe.ps1
#   -SkipServerRestart   talkaction ja carregada de uma rodada anterior
#   -KeepTalkAction      nao remover/reiniciar no final (para iterar)
```

O script instala `zz_pouch_e2e.lua` (talkaction `!pouchtest`, so responde a char
de conta de teste) em `server/data/scripts/talkactions/player/`, reinicia o
servidor, roda o probe e **remove tudo** no final. Requer a stack docker no ar.

O que ele prova, em ordem: a oferta chega com preco 390 e itemId 23721 → a
compra debita 390 e entrega na Store Inbox → a oferta vira "You already have a
gold pouch." → a pouch abre (32 slots, paginada) → moeda entra e item comum e
recusado (`You can only place gold, platinum and crystal coins...`) → quick loot
**sem** configurar deixa o ouro na mochila comum → marcada como container da
categoria Gold (0x90 acao 0, categoria 30), o quick loot manda o ouro para
dentro dela → devolve o estado (pouch removida, coins repostos).

### Falhas esperadas hoje (achados reais, nao flakiness)

- `[unica] sem_2a_pouch` — o servidor **entrega uma 2a pouch** (e cobra de novo)
  se o pacote de compra chegar mesmo com a oferta desabilitada:
  `parseBuyStoreOffer` (`server/data/libs/gamestore/parsers.lua`) nao recheca
  `OFFER_TYPE_ITEM_UNIQUE` — quem checa e so o `player.lua`, que apenas pinta o
  botao como desabilitado.
- `[ui-gap] updateLootContainer` — `g_game.updateLootContainer` nao existe no
  nosso engine e cai no auto-stub do `rubinot_compat`: o "Manage Loot
  Containers" (`quickloot.lua:249`) e o "Enable/Disable auto loot" do menu de
  contexto (`gameinterface.lua:1334`) **nao mandam nada ao servidor**. O bind
  que serve e o `g_game.openContainerQuickLoot(action, category, pos, id,
  stackpos, useMainAsFallback)` — e o probe prova que por ele funciona.
- `[ui-gap] isLootPouch` — `Item:isLootPouch()` e stub `false` no
  `rubinot_compat`, entao a opcao de auto loot no menu de contexto da pouch
  nunca aparece (`gameinterface.lua:1328`).

Juntos, os dois ultimos significam que hoje o jogador **compra a pouch mas nao
tem como arma-la pela UI** — o efeito automatico so liga pelo protocolo.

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
