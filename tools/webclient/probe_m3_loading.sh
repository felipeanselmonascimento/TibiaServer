#!/bin/bash
# Sonda E2E do overlay de carregando (janelas do HUD): login, clica em Quests e confere que o
# overlay com o brasao aparece na hora, cobre os botoes/mapa (elementFromPoint) e engole o
# teclado; espera a janela abrir e confere que o overlay sumiu. Repete com a Store (a mais
# pesada: categorias 0xFB + Home 0xFC). No fim dispara mais um Quests so' para o screenshot
# final sair com o overlay na tela.
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_m3_loading.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
# estado do overlay + o que esta' por cima do botao Store e do centro do mapa + teclado bloqueado?
CHK='(function(){var g=window.__game;var ov=document.querySelector("[data-testid=loading-overlay]");var b=document.querySelector("[data-testid=store-button]").getBoundingClientRect();var m=document.querySelector("[data-testid=map-host]").getBoundingClientRect();var overBtn=document.elementFromPoint(b.left+b.width/2,b.top+b.height/2);var overMap=document.elementFromPoint(m.left+m.width/2,m.top+m.height/2);var p0=g.player.visualPosition;var ev=new KeyboardEvent("keydown",{key:"ArrowUp",bubbles:true,cancelable:true});window.dispatchEvent(ev);return {pending:g.pendingWindow,overlay:!!ov,text:ov?ov.textContent:null,crest:!!(ov&&ov.querySelector("img.loading-crest")),btnCovered:!!(overBtn&&overBtn.closest("[data-testid=loading-overlay]")),mapCovered:!!(overMap&&overMap.closest("[data-testid=loading-overlay]")),keyBlocked:ev.defaultPrevented,pos:p0.x+","+p0.y}})()'
QUESTS='(function(){document.querySelector("[data-testid=quests-button]").click();return "clicou Quests"})()'
QDONE='(function(){var g=window.__game;return {pending:g.pendingWindow,overlay:!!document.querySelector("[data-testid=loading-overlay]"),open:g.questLogOpen,dom:!!document.querySelector("[data-testid=questlog-window]"),quests:g.questLog.quests.length}})()'
CLOSE='(function(){window.__game.closeModal();return "closeModal"})()'
STORE='(function(){document.querySelector("[data-testid=store-button]").click();return "clicou Store"})()'
SDONE='(function(){var g=window.__game;return {pending:g.pendingWindow,overlay:!!document.querySelector("[data-testid=loading-overlay]"),open:g.store.open,loading:g.store.loading,page:!!g.store.page,dom:!!document.querySelector("[data-testid=store-window]")||!!document.querySelector(".store-window"),cats:g.store.categories.length}})()'
CLOSES='(function(){window.__game.closeStore();return "closeStore"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$QUESTS@12;;$CHK@12.4;;$QDONE@17;;$CLOSE@17.5;;$STORE@18;;$CHK@18.4;;$SDONE@23;;$CLOSES@23.5;;$QUESTS@25" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 26 "$S/shot_m3loading.png" "$S/probe_m3loading.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-700
