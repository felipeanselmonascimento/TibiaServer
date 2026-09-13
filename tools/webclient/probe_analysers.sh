#!/bin/bash
# Sonda E2E dos analysers (Hunting/Loot/Supply): login com um personagem forte perto de ratos
# (Sorcerer 2 no depot de Thais), ataca o monstro mais perto e confere que o 0xCC (dano), o
# 0xD1 (kill) e o 0xA0 (XP) alimentam o session.hunt e os tiles. O loot (0xCF) so' vem quando
# o corpo e' saqueado (quick loot / loot pouch), entao e' relatado sem exigencia.
#   PROBE_ACCOUNT=@test2 bash tools/webclient/probe_analysers.sh "Sorcerer 2"
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Sorcerer 2"}; ACCOUNT=${PROBE_ACCOUNT:-@test2}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
ATTACK='(function(){var g=window.__game;if(!g)return "sem sessao";g.traceOpcodes=true;var p=g.player.position;var best=null,bd=99;g.map.creatures?g.map.creatures.forEach(function(c){}):0;var cs=[];for(var dy=-7;dy<=7;dy++)for(var dx=-7;dx<=7;dx++){var t=g.map.getTile({x:p.x+dx,y:p.y+dy,z:p.z});if(!t)continue;t.things.forEach(function(th){if(th.isCreature&&th.creatureType===1){var d=Math.max(Math.abs(dx),Math.abs(dy));if(d<bd){bd=d;best=th}}})}if(!best)return "sem monstro a 7 sqm";window.__probeSession=g.hunt.elapsedMs(Date.now());g.attack(best.id);return "atacando "+best.name+" a "+bd+" sqm (sessao "+window.__probeSession+" ms)"})()'
STATE='(function(){var g=window.__game;var h=g.hunt;var q=function(t){var e=document.querySelector("[data-testid="+t+"]");return e?e.textContent:null};return {active:h.active,elapsed:h.elapsedMs(Date.now()),damage:h.damage,healing:h.healing,kills:h.killCount,killList:h.sortedKills().slice(0,3),xp:h.xpGain,lootEntries:[...h.loot.values()].slice(0,5),supplies:[...h.supplies.values()].slice(0,3),dom:{session:q("hunt-session"),xp:q("hunt-xp"),kills:q("hunt-kills"),balance:q("hunt-balance"),loot:q("loot-value"),supply:q("supply-value")}}})()'
RESTART='(function(){document.querySelector("[data-testid=hunt-restart]").click();var h=window.__game.hunt;return {afterReset:{damage:h.damage,kills:h.killCount,xp:h.xpGain,loot:h.loot.size}}})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$ATTACK@14;;$ATTACK@20;;$STATE@26;;$RESTART@27;;$BYE@29" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 31 "$S/shot_analysers.png" "$S/probe_analysers.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-900
