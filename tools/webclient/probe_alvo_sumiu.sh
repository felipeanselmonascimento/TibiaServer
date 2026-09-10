#!/bin/bash
# Sonda E2E: alvo que SOME nao pode travar o Helper. Criatura que sai da tela (morreu
# longe, andou para fora da janela, foi teleportada) sai do TILE mas continua conhecida
# por id, com a ultima vida e posicao — um fantasma. O Helper tratava fantasma como alvo
# vivo: o quadrado vermelho ficava num tile vazio, o auto target reatacava o id morto e a
# rota da hunt nunca voltava a andar.
#
# A sonda liga a hunt de verdade, espera o Helper marcar um bicho e entao faz o MESMO que
# o servidor faz quando a criatura some (`DeleteOnMap` -> `map.removeThing`), conferindo
# que o Helper larga o alvo e volta a caçar.
#   bash tools/webclient/probe_alvo_sumiu.sh ["Knight Noob 3"] [@test3]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-alvosumiu}"; mkdir -p "$S"
CHAR=${1:-"Knight Noob 3"}; ACCOUNT=${2:-${PROBE_ACCOUNT:-@test3}}
export PROBE_SIZE=${PROBE_SIZE:-900,420}
export PROBE_UA="Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado"})()'
ENTER='(function(){var li=[].slice.call(document.querySelectorAll("[data-testid=character-list] li button")).find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'

LIGA='(function(){var g=window.__game;g.autopilotStart("newhaven");
  window.__estado=function(){var h=g.helper.status,p=g.player;
    return {fase:g.autopilot.phase,alvoDoJogo:p.attackingId,alvoDoHelper:h.targetId+" "+h.targetName,motivo:h.reasons.target,rota:h.reasons.route}};
  return new Promise(function(r){setTimeout(function(){r(window.__estado())},4000)})})()'

# espera o Helper marcar um bicho de verdade
ESPERA='(function(){var g=window.__game;return new Promise(function(r){var n=0;var t=setInterval(function(){n++;
  var id=g.player.attackingId,c=id?g.map.getCreatureById(id):null;
  if(c&&g.map.isOnMap(c)){clearInterval(t);window.__alvo=c;r({achou:true,alvo:c.name,id:c.id,estado:window.__estado()})}
  else if(n>40){clearInterval(t);r({achou:false,estado:window.__estado()})}},500)})})()'

# some com o alvo do jeito que o servidor faz (DeleteOnMap tira do tile e o id fica no cache)
SOME='(function(){var g=window.__game,c=window.__alvo;if(!c)return "sem alvo";
  c.healthPercent=80; // fantasma VIVO: o caso dificil (andou para fora da tela, nao morreu)
  g.map.removeThing(c);
  var fantasma={aindaNoCache:!!g.map.getCreatureById(c.id),noMapa:g.map.isOnMap(c),vida:c.healthPercent};
  return new Promise(function(r){setTimeout(function(){var e=window.__estado();
    r({fantasma:fantasma,largouOAlvo:e.alvoDoJogo!==c.id,alvoDoHelperMudou:e.alvoDoHelper.indexOf(String(c.id)+" ")!==0,estado:e,
       log:g.helper.status.log.slice(-4).map(function(l){return l.kind+"/"+l.text})})},2500)})})()'

# de olho por mais um tempo: tem que estar caçando ou andando, nunca parado no fantasma
SEGUE='(function(){var g=window.__game;return new Promise(function(r){setTimeout(function(){var e=window.__estado();
  r({estado:e,presoNoFantasma:e.alvoDoJogo===(window.__alvo?window.__alvo.id:-1),kills:g.autopilot.kills})},6000)})})()'

STOP='(function(){window.__game.autopilotStop();return "parando"})()'
BYE='(function(){window.__game.disconnect();return "fim"})()'

PROBE_EVALS="$LOGIN@3;;$ENTER@8;;$LIGA@16;;$ESPERA@22;;$SOME@45;;$SEGUE@50;;$STOP@58;;$BYE@61" \
  node "$(dirname "$0")/../web/headless_probe.mjs" "http://localhost:5173/?ui=mobile" 63 "$S/shot.png" "$S/alvo.log" 2>&1 \
  | grep "eval@\|EXCEPTION" | cut -c1-460
