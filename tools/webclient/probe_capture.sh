#!/bin/bash
# Captura os payloads REAIS decifrados de uma sessao (login + 2 passos) para virar
# fixture de teste (tests/fixtures/*.json): sai no $PROBE_OUT/capture.log como base64
# (linha "[eval@20s]"); e loga a pilha de coisas dos tiles ao redor ("[eval@16s]").
#   bash tools/webclient/probe_capture.sh ["Knight 2"]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 2"}; ACCOUNT=${PROBE_ACCOUNT:-@test2}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
# liga a gravacao ANTES de conectar: o hook expoe __game logo que cria a sessao (antes do connect)
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();var t=setInterval(function(){if(window.__game){window.__game.recordPayloads=true;clearInterval(t)}},5);r("entrou com '"$CHAR"'")},200)})})()'
TILE='(function(){var g=window.__game;if(!g)return "sem sessao";var p=g.player.position;var out={pos:p,tiles:{}};for(var dy=-8;dy<=8;dy++)for(var dx=-11;dx<=11;dx++){var t=g.map.getTile({x:p.x+dx,y:p.y+dy,z:p.z});if(t&&t.things.length)out.tiles[dx+","+dy]=t.things.map(function(x){return x.isCreature?"C:"+x.name+":"+x.outfit.lookType:x.id})}return out})()'
DUMP='(function(){var g=window.__game;if(!g)return "sem sessao";return g.recordedPayloads.map(function(p){var s="";for(var i=0;i<p.length;i++)s+=String.fromCharCode(p[i]);return btoa(s)})})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$TILE@16;;$DUMP@20;;$BYE@22" PROBE_KEYS="ArrowRight@12;ArrowLeft@14" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 24 "$S/shot.png" "$S/capture.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]" | cut -c1-300
