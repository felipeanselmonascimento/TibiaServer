#!/bin/bash
# Palavras-chave da fala do NPC: cumprimenta o NPC mais proximo, confere que a janela
# mostra a palavra SEM as chaves e como botao, clica nela e ve se o NPC responde.
# Confere tambem que o console e o balao na tela nao tem mais "{" nenhum.
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Rook 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login";})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).filter(function(l){return l.textContent.indexOf("'"$CHAR"'")===0})[0];if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou")},200)})})()'
ACHA='(function(){var g=window.__game,p=g.player.position,perto=null,d=99;g.map.creatures.forEach(function(c){if(!c.isNpc)return;var dd=Math.max(Math.abs(c.position.x-p.x),Math.abs(c.position.y-p.y));if(c.position.z===p.z&&dd<d){d=dd;perto=c}});if(!perto)return "sem NPC por perto";window.__npc=perto;if(g.greetNpc){g.greetNpc(perto)}else{g.talkToNpc("hi")}return "cumprimentou "+perto.name+" a "+d+" sqm"})()'
JANELA='(function(){var el=document.querySelector("[data-testid=npc-dialog]");if(!el)return "sem janela";var log=document.querySelector("[data-testid=npc-log]");var chaves=[].slice.call(log.querySelectorAll(".npc-key")).map(function(b){return b.textContent});return {janela:true, chaves:chaves, temChaveNoTexto:log.textContent.indexOf("{")>=0, texto:log.textContent.slice(0,150)}})()'
LIMPO='(function(){var g=window.__game;var linhas=[];g.chat.tabs.forEach(function(t){t.lines.forEach(function(l){linhas.push(l.text)})});var mapa=[];g.map.staticTexts&&g.map.staticTexts.forEach(function(t){mapa.push(t.text||"")});return {console:linhas.filter(function(t){return /[{}]/.test(t)}), naTela:mapa.filter(function(t){return /[{}]/.test(t)}), amostra:linhas.slice(-2)}})()'
CLICA='(function(){var b=document.querySelector("[data-testid=npc-log] .npc-key");if(!b)return "sem palavra-chave";var palavra=b.textContent;window.__antes=document.querySelector("[data-testid=npc-log]").textContent.length;b.click();return "clicou em "+palavra})()'
RESPOSTA='(function(){var log=document.querySelector("[data-testid=npc-log]");var t=log.textContent;return {cresceu:t.length>window.__antes, fim:t.slice(-170)}})()'
BYE='(function(){if(window.__game)window.__game.disconnect();return "logout"})()'
PROBE_EVALS="$LOGIN@4;;$ENTER@9;;$ACHA@20;;$JANELA@24;;$LIMPO@25;;$CLICA@27;;$RESPOSTA@31;;$BYE@34" \
  node /c/Users/felip/Desktop/Tibia/tools/web/headless_probe.mjs http://localhost:5173/ 33 "$S/shot_npc.png" "$S/probe_npc.log" 2>&1 | grep -E "eval@(20|24|25|27|31)"
echo "foto: $S/shot_npc.png"
