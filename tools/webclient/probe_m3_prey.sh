#!/bin/bash
# Sonda E2E do M3 (prey): login, abre a janela de prey (0xED), confere os 3 slots (0xE8),
# precos (0xE9) e wildcards (0xEE), e grava os payloads em base64 (fixture). Nao mexe
# nos slots (reroll custa gold/wildcards e escolher prey muda o estado do personagem).
#   PROBE_ACCOUNT=@test3 bash tools/webclient/probe_m3_prey.sh "Knight 3"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();var t=setInterval(function(){if(window.__game){window.__game.recordPayloads=true;clearInterval(t)}},5);r("entrou com '"$CHAR"'")},200)})})()'
TRACE='(function(){var g=window.__game;if(!g)return "sem sessao";g.traceOpcodes=true;var p=g.prey;return {loadedAtLogin:p.loaded,states:p.slots.map(function(s){return s.state}),prices:[p.rerollPrice,p.bonusRerollWildcards,p.listAllWildcards],wildcards:g.player.resources.get(10),races:g.__races||null}})()'
REQ='(function(){document.querySelector("[data-testid=prey-button]").click();return "requestPrey"})()'
STATE='(function(){var g=window.__game;var p=g.prey;var dom=!!document.querySelector("[data-testid=prey-window]");var cards=[...document.querySelectorAll("[data-testid^=prey-slot-]")].map(function(c){return c.dataset.state});var px=[...document.querySelectorAll("[data-testid=prey-window] canvas")].map(function(c){var d=c.getContext("2d").getImageData(0,0,64,64).data;var n=0;for(var i=3;i<d.length;i+=4)if(d[i])n++;return n});return {open:g.preyOpen,dom:dom,cards:cards,slots:p.slots.map(function(s){return {state:s.state,monster:s.monster&&s.monster.name,bonus:s.bonus,time:s.timeLeft,free:s.nextFreeReroll,opt:s.option,n:s.monsters.length,races:s.raceIds.length,names:s.monsters.slice(0,3).map(function(m){return m.name})}}),prices:[p.rerollPrice,p.bonusRerollWildcards,p.listAllWildcards],canvasPx:px}})()'
DUMP='(function(){var g=window.__game;return g.recordedPayloads.filter(function(p){return p[0]===0xe8||p[0]===0xe9||p[0]===0xe7}).map(function(p){var s="";for(var i=0;i<p.length;i++)s+=String.fromCharCode(p[i]);return btoa(s)})})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$TRACE@11;;$REQ@12;;$STATE@18;;$DUMP@19;;$BYE@21" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 23 "$S/shot_m3p.png" "$S/probe_m3p.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-700
