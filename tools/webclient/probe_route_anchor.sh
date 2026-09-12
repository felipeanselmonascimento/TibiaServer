#!/bin/bash
# Sonda da ANCORA DE ANDAR da rota (autopilot_hunts.lua -> sendRoute -> Route.ts):
# liga a hunt de varios andares (yalahar_cults), espera a copia ficar pronta e confere
# que os 4 nodes de troca de andar chegaram ao client com o tile da escada em `back`,
# ja' nas coordenadas da instancia. No fim para a cacada e desloga.
#   bash tools/webclient/probe_route_anchor.sh [segundos=70]
S="${PROBE_OUT:-${TEMP:-/tmp}/elysera-webclient-probe}"; mkdir -p "$S"
SECS=${1:-70}; ACCOUNT=${PROBE_ACCOUNT:-@test6}; CHAR=${PROBE_CHAR:-"Knight Noob 6"}
LOGIN='(function(){function set(id,v){var e=document.getElementById(id);var s=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value").set;s.call(e,v);e.dispatchEvent(new Event("input",{bubbles:true}));}set("email","'"$ACCOUNT"'");set("password","test");document.querySelector("[data-testid=login-submit]").click();return "login enviado";})()'
ENTER='(function(){var li=[...document.querySelectorAll("[data-testid=character-list] li button")].find(function(l){return l.textContent.indexOf("'"$CHAR"'")>=0});if(!li)return "sem personagem";li.click();return new Promise(function(r){setTimeout(function(){document.querySelector("[data-testid=enter-game]").click();r("entrou com '"$CHAR"'")},200)})})()'
START='(function(){window.__game.autopilotStart("yalahar_cults");return "start yalahar_cults"})()'
ROUTE='(function(){var a=window.__game.autopilot;var n=a.route.length;var anc=a.route.map(function(p,i){return {i:i,p:p.x+","+p.y+","+p.z,back:p.back?p.back.x+","+p.back.y+","+p.back.z:null}}).filter(function(e){return e.back});var zs={};a.route.forEach(function(p){zs[p.z]=(zs[p.z]||0)+1});return {phase:a.phase,nodes:n,andares:zs,ancoras:anc}})()'
STOP='(function(){window.__game.autopilotStop();return "stop"})()'
BYE='(function(){window.__game.disconnect();return "logout"})()'
EVALS="$LOGIN@3;;$ENTER@8;;$START@12"
for t in $(seq 25 15 $((SECS-5))); do EVALS="$EVALS;;$ROUTE@$t"; done
EVALS="$EVALS;;$STOP@$((SECS));;$BYE@$((SECS+1))"
PROBE_EVALS="$EVALS" node "$(dirname "$0")/../web/headless_probe.mjs" http://localhost:5173/ $((SECS+3)) "$S/shot_anchor.png" "$S/probe_anchor.log" 2>&1 | grep "eval@\|EXCEPTION" | cut -c1-900
