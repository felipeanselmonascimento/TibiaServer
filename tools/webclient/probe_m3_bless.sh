#!/bin/bash
# Sonda E2E do M3 (blessings): login, le o status do login (0x9C), pede a janela (0xCF -> 0x9B),
# confere lista/perdas/historico no DOM e grava o payload em base64. Nao compra.
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_m3_bless.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();var t=setInterval(function(){if(window.__game){window.__game.recordPayloads=true;clearInterval(t)}},5);r("entrou com '"$CHAR"'")},200)})})()'
TRACE='(function(){var g=window.__game;if(!g)return "sem sessao";g.traceOpcodes=true;var b=g.blessings;return "trace on; status bits="+b.bits.toString(2)+" state="+b.visualState+" count="+b.count})()'
OPEN='(function(){document.querySelector("[data-testid=blessings-button]").click();return "requestBlessings"})()'
STATE='(function(){var g=window.__game;var b=g.blessings;var d=b.dialog;return {open:b.open,dom:!!document.querySelector("[data-testid=blessings-window]"),rows:document.querySelectorAll("[data-testid=bless-list] li").length,summary:(document.querySelector("[data-testid=bless-summary]")||{}).textContent,dialog:d&&{n:d.blessings.length,owned:d.blessings.filter(function(e){return e.count>0}).map(function(e){return e.name}),pvp:[d.pvpMinXpLoss,d.pvpMaxXpLoss],pve:d.pveXpLoss,equip:[d.equipPvpLoss,d.equipPveLoss],promoted:d.promoted,skull:d.skull,aol:d.aol,logs:d.logs.length,lastLog:d.logs[0]}}})()'
DUMP='(function(){var g=window.__game;return g.recordedPayloads.filter(function(p){return p[0]===0x9b}).map(function(p){var s="";for(var i=0;i<p.length;i++)s+=String.fromCharCode(p[i]);return btoa(s)})})()'
CLOSE='(function(){window.__game.closeBlessings();return "close"})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$TRACE@11;;$OPEN@12;;$STATE@16;;$DUMP@17;;$CLOSE@18;;$BYE@20" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 22 "$S/shot_m3bl.png" "$S/probe_m3bl.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-900
