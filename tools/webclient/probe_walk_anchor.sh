#!/bin/bash
# Sonda visual do "tile que desenha a criatura andando": congela o jogador e o NPC mais
# proximo no MEIO de um passo (walk.startedAt no passado com duracao enorme => progresso
# fixo em 50%) para norte ou oeste e tira o screenshot. Antes do fix o tile de origem
# (desenhado depois do destino) cobria metade do sprite; depois, o sprite fica inteiro.
#   bash tools/webclient/probe_walk_anchor.sh N|W [saida.png]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
DIR=${1:-N}; OUT=${2:-$S/shot_anchor_$DIR.png}; CHAR=${PROBE_CHAR:-"Knight 3"}; ACCOUNT=${PROBE_ACCOUNT:-@test3}
if [ "$DIR" = N ]; then DX=0; DY=1; D=0; else DX=1; DY=0; D=3; fi
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou")},200)})})()'
# origem = tile ao sul/leste do atual; destino = tile atual (a criatura ja' esta' no destino, como no 0x6D)
FREEZE='(function(){var g=window.__game;var now=Date.now();function freeze(c){var to=c.position;c.direction='$D';c.walk={from:{x:to.x+'$DX',y:to.y+'$DY',z:to.z},to:{x:to.x,y:to.y,z:to.z},direction:'$D',startedAt:now-5e6,duration:1e7};return c.name}var names=[freeze(g.player)];var best=null,bd=99;for(var t of g.map.tilesInRange(g.player.position,7,5,g.player.position.z)){for(var th of t.things){if(th.isCreature&&th!==g.player){var d=Math.abs(th.position.x-g.player.position.x)+Math.abs(th.position.y-g.player.position.y);if(d<bd){bd=d;best=th}}}}if(best)names.push(freeze(best));return "congelados a 50% do passo '$DIR': "+names.join(", ")})()'
BYE='(function(){if(window.__game){window.__game.disconnect();return "logout enviado"}return "sem sessao"})()'
PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$FREEZE@11;;$BYE@11.7" node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ 12 "$OUT" "$S/probe_anchor_$DIR.log" 2>&1 | grep "eval@11\|screenshot"
