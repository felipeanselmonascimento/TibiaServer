#!/bin/bash
# Sonda E2E do M2: login, abre a mochila (0x6E), pede canais e entra no 1o, olha o
# proprio personagem, ataca a criatura mais proxima, anda por click (A*) e loga tudo.
#   bash tools/webclient/probe_m2.sh ["Knight 2"]
# Saida: $PROBE_OUT/probe_m2.log + shot_m2.png (padrao $TEMP/elysera-webclient-probe)
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
CHAR=${1:-"Knight 2"}; ACCOUNT=${PROBE_ACCOUNT:-@test2}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
TRACE='(function(){var g=window.__game;if(!g)return "sem sessao";g.traceOpcodes=true;return "trace on"})()'
OPENBP='(function(){var g=window.__game;var bp=g.player.inventory[3];if(!bp)return "sem mochila";g.use(bp);return "use mochila "+bp.id})()'
CHANNELS='(function(){window.__game.requestChannels();return "canais pedidos"})()'
JOIN='(function(){var g=window.__game;var c=g.chat.channels[0];if(!c)return "sem canais: "+JSON.stringify(g.chat.channels);g.joinChannel(c.id);return "join "+c.name})()'
LOOK='(function(){var g=window.__game;g.look(g.player);return "look self"})()'
ATTACK='(function(){var g=window.__game;var p=g.player.position;var best=null,bd=99;for(var dy=-7;dy<=7;dy++)for(var dx=-7;dx<=7;dx++){var t=g.map.getTile({x:p.x+dx,y:p.y+dy,z:p.z});if(!t)continue;for(var i=0;i<t.things.length;i++){var th=t.things[i];if(th.isCreature&&th.id!==g.player.id){var d=Math.max(Math.abs(dx),Math.abs(dy));if(d<bd){bd=d;best=th}}}}if(!best)return "sem criatura";g.attack(best.id);return "attack "+best.name+" ("+best.id+") d="+bd})()'
WALKTO='(function(){var g=window.__game;var p=g.player.visualPosition;var ok=g.autoWalkTo({x:p.x-3,y:p.y,z:p.z});return "autowalk "+ok+" de "+p.x+","+p.y})()'
STATE='(function(){var g=window.__game;var q=function(s){var e=document.querySelector(s);return e?e.textContent:null};return {state:q("[data-testid=session-state]"),stats:q("[data-testid=hud-stats]"),containers:[...g.containers.values()].map(function(c){return c.name+":"+c.items.length+"/"+c.capacity}),tabs:g.chat.tabs.map(function(t){return t.name+"("+t.lines.length+")"}),attacking:g.player.attackingId,serverLog:g.chat.tab("server").lines.slice(-4).map(function(l){return l.text}),def:g.chat.tab("default").lines.slice(-4).map(function(l){return l.text})}})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_KEYS="ArrowRight@21;ArrowRight@21.3;ArrowUp@22;ArrowLeft@23" PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$TRACE@11;;$OPENBP@12;;$CHANNELS@13;;$JOIN@15;;$LOOK@16;;$ATTACK@17;;$WALKTO@19;;$STATE@24;;$BYE@27" \
  node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 29 "$S/shot_m2.png" "$S/probe_m2.log" 2>&1 | grep -v "vite\|DevTools\|favicon\|\[attach\]\|Ping\|-> 0x1d\|-> 0x1e" | cut -c1-400
