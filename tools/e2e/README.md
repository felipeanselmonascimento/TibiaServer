# E2E da janela de Options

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
